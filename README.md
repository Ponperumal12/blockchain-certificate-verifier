# 🎓 Blockchain-Based Certificate Verification System

An end-to-end decentralized credential issuance and verification platform built on the **Polygon Amoy Testnet** and **Flutter**. This system eliminates fake certificates by anchoring academic credentials immutably onto the blockchain, allowing instant verification via QR code scanning.

---

## 🚀 Key Features
* **Decentralized Immutability:** Uses Solidity smart contracts deployed on Polygon Amoy to store certificate states permanently.
* **IPFS Metadata Storage:** Utilizes Pinata IPFS for decentralized and cost-effective file storage of certificate PDFs.
* **Dual UI Dashboard:** * **Issuer Portal (College Admin):** Premium dark-themed form to upload student records and mint blockchain credentials.
  * **Verifier Portal (Public/HR):** Live QR code scanner/manual ID lookups for instant on-chain credential authenticity verification.
* **Premium Academic Aesthetic:** Tailored dark mode using a Midnight Charcoal, Regal Gold, and Emerald Green visual identity.

---

## 🛠️ System Architecture



1. **Issuer** uploads student info + PDF -> PDF stored on **Pinata IPFS** -> Returns CID (Hash).
2. **Issuer** signs transaction -> Smart contract mints certificate on **Polygon Amoy Testnet**.
3. **Smart Contract** returns a unique Certificate ID -> Generated into a **QR Code**.
4. **Verifier** scans the QR Code -> Fetches immutable data directly from the **Blockchain** -> Status: Verified ✅ or Tampered ❌.

---

## 💻 Tech Stack
* **Smart Contracts:** Solidity, Hardhat 3, TypeScript, Hardhat Ignition
* **Mobile Frontend:** Flutter, Dart, Web3dart, QR Code Scanner
* **Storage:** Pinata IPFS (Decentralized Storage)
* **Network:** Polygon Amoy Testnet

---

## 📂 Deployed Contract Details
* **Network:** Polygon Amoy Testnet (Chain ID: 80002)
* **Contract Address:** `0x60274639aE48e08E8b8Cb654E3e12e326b563Ec9`
* **Explorer Link:** [View on PolygonScan Amoy](https://amoy.polygonscan.com/address/0x60274639aE48e08E8b8Cb654E3e12e326b563Ec9)

---

## 🛠️ Installation & Setup

### 1. Backend Setup ###
```bash
cd backend-contracts
npm install
# Configure your private key in hardhat.config.ts
npx hardhat ignition deploy ./ignition/modules/deploy.ts --network amoy 


### 2.Frontend Setup

cd frontend-app
flutter pub get
# Update your Admin Private Key and Pinata Token in lib/
flutter run