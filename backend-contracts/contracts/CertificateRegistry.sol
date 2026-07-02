// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract CertificateRegistry {
    address public owner;

    struct Certificate {
        string studentName;
        string regNumber;
        string department;
        string ipfsHash;
        uint256 issueDate;
        bool isValid;
    }

    mapping(string => Certificate) private certificates;

    event CertificateIssued(
        string indexed certId,
        string studentName,
        string regNumber,
        string department,
        string ipfsHash,
        uint256 issueDate
    );

    modifier onlyOwner() {
        require(msg.sender == owner, "Only the college owner can issue certificates");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

   
    function issueCertificate(
        string memory _certId,
        string memory _studentName,
        string memory _regNumber,
        string memory _department,
        string memory _ipfsHash
    ) public onlyOwner {
        require(!certificates[_certId].isValid, "Certificate already exists");

        certificates[_certId] = Certificate({
            studentName: _studentName,
            regNumber: _regNumber,
            department: _department,
            ipfsHash: _ipfsHash,
            issueDate: block.timestamp,
            isValid: true
        });

        emit CertificateIssued(
            _certId,
            _studentName,
            _regNumber,
            _department,
            _ipfsHash,
            block.timestamp
        );
    }

    /**
     * @dev Fetch certificate details for verification. Callable by anyone.
     */
    function getCertificate(string memory _certId)
        public
        view
        returns (
            string memory studentName,
            string memory regNumber,
            string memory department,
            string memory ipfsHash,
            uint256 issueDate,
            bool isValid
        )
    {
        require(certificates[_certId].isValid, "Certificate does not exist");
        Certificate memory cert = certificates[_certId];
        return (
            cert.studentName,
            cert.regNumber,
            cert.department,
            cert.ipfsHash,
            cert.issueDate,
            cert.isValid
        );
    }
}