import 'package:http/http.dart' as http;
import 'package:wallet/wallet.dart' show EthereumAddress;
import 'package:web3dart/web3dart.dart';

/// Model representing an on-chain certificate record.
class CertificateRecord {
  final String studentName;
  final String regNumber;
  final String department;
  final String ipfsHash;
  final DateTime issueDate;
  final bool isValid;

  const CertificateRecord({
    required this.studentName,
    required this.regNumber,
    required this.department,
    required this.ipfsHash,
    required this.issueDate,
    required this.isValid,
  });
}

/// Service layer for all interactions with the CertificateRegistry smart contract.
class BlockchainService {
  // ─── Network Configuration ───────────────────────────────────────────────
  static const String _rpcUrl = 'https://rpc-amoy.polygon.technology';
  static const String _contractAddress =
      '0x60274639aE48e08E8b8Cb654E3e12e326b563Ec9';

  // ─── Admin Private Key Placeholder ───────────────────────────────────────
  // ⚠️  IMPORTANT: Replace the placeholder below with the actual admin private
  //     key for the issuer wallet. NEVER commit the real key to version control.
  //     In production, use environment variables or a secure secrets manager.
  //     Format: 64 hex characters WITHOUT the '0x' prefix.
  static const String _adminPrivateKey =
      'YOUR_ADMIN_PRIVATE_KEY_HERE'; // e.g. 'a1b2c3d4e5f6...' (64 hex chars, no 0x prefix)

  // ─── Contract ABI ────────────────────────────────────────────────────────
  static const String _abi = '''
[
  {
    "inputs": [
      {"internalType": "string", "name": "_certId",      "type": "string"},
      {"internalType": "string", "name": "_studentName", "type": "string"},
      {"internalType": "string", "name": "_regNumber",   "type": "string"},
      {"internalType": "string", "name": "_department",  "type": "string"},
      {"internalType": "string", "name": "_ipfsHash",    "type": "string"}
    ],
    "name": "issueCertificate",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_certId", "type": "string"}
    ],
    "name": "getCertificate",
    "outputs": [
      {"internalType": "string",  "name": "studentName", "type": "string"},
      {"internalType": "string",  "name": "regNumber",   "type": "string"},
      {"internalType": "string",  "name": "department",  "type": "string"},
      {"internalType": "string",  "name": "ipfsHash",    "type": "string"},
      {"internalType": "uint256", "name": "issueDate",   "type": "uint256"},
      {"internalType": "bool",    "name": "isValid",     "type": "bool"}
    ],
    "stateMutability": "view",
    "type": "function"
  }
]
''';

  // ─── Internal State ───────────────────────────────────────────────────────
  late final Web3Client _client;
  late final DeployedContract _contract;
  late final ContractFunction _issueFn;
  late final ContractFunction _getFn;
  bool _initialized = false;

  // ─── Initialization ───────────────────────────────────────────────────────
  Future<void> init() async {
    if (_initialized) return;
    _client = Web3Client(_rpcUrl, http.Client());
    _contract = DeployedContract(
      ContractAbi.fromJson(_abi, 'CertificateRegistry'),
      EthereumAddress.fromHex(_contractAddress),
    );
    _issueFn = _contract.function('issueCertificate');
    _getFn = _contract.function('getCertificate');
    _initialized = true;
  }

  // ─── Read: getCertificate ─────────────────────────────────────────────────
  /// Queries the blockchain for the certificate identified by [certId].
  /// Throws a [BlockchainException] when the certificate does not exist,
  /// is marked invalid, or if a network / RPC error occurs.
  Future<CertificateRecord> getCertificate(String certId) async {
    await init();
    try {
      final results = await _client.call(
        contract: _contract,
        function: _getFn,
        params: [certId],
      );

      // Destructure the returned tuple
      final studentName = results[0] as String;
      final regNumber = results[1] as String;
      final department = results[2] as String;
      final ipfsHash = results[3] as String;
      final issueTimestamp = (results[4] as BigInt).toInt();
      final isValid = results[5] as bool;

      // A zeroed-out timestamp means the cert ID was never registered.
      if (issueTimestamp == 0) {
        throw BlockchainException(
            'Certificate not found on the blockchain. Please verify the QR code.');
      }

      return CertificateRecord(
        studentName: studentName,
        regNumber: regNumber,
        department: department,
        ipfsHash: ipfsHash,
        issueDate: DateTime.fromMillisecondsSinceEpoch(
            issueTimestamp * 1000,
            isUtc: true),
        isValid: isValid,
      );
    } on BlockchainException {
      rethrow;
    } catch (e) {
      throw BlockchainException('Failed to retrieve certificate: $e');
    }
  }

  // ─── Write: issueCertificate ──────────────────────────────────────────────
  /// Issues a new certificate on-chain.
  /// Returns the transaction hash string on success.
  /// Throws a [BlockchainException] if the admin private key is not set or if
  /// the transaction fails.
  Future<String> issueCertificate({
    required String certId,
    required String studentName,
    required String regNumber,
    required String department,
    required String ipfsHash,
  }) async {
    await init();

    if (_adminPrivateKey == 'YOUR_ADMIN_PRIVATE_KEY_HERE' ||
        _adminPrivateKey.isEmpty) {
      throw BlockchainException(
          'Admin private key is not configured. Please set the private key in blockchain_service.dart.');
    }

    try {
      // Build credentials from the admin private key hex string.
      // EthPrivateKey.fromHex expects a 64-char hex string (with or without 0x).
      final credentials = EthPrivateKey.fromHex(_adminPrivateKey);
      final chainId = await _client.getChainId();

      final txHash = await _client.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: _contract,
          function: _issueFn,
          parameters: [certId, studentName, regNumber, department, ipfsHash],
        ),
        chainId: chainId.toInt(),
      );

      return txHash;
    } on BlockchainException {
      rethrow;
    } catch (e) {
      throw BlockchainException('Transaction failed: $e');
    }
  }

  void dispose() {
    if (_initialized) {
      _client.dispose();
    }
  }
}

/// Typed exception for all blockchain-layer errors.
class BlockchainException implements Exception {
  final String message;
  const BlockchainException(this.message);

  @override
  String toString() => message;
}
