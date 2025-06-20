# 🔐 Decentralized KYC Identity System

A comprehensive blockchain-based identity verification system that enables users to verify their identity once and share proof with multiple dApps through secure access tokens and permissions.

## 🌟 Features

- **📋 Identity Submission**: Users can submit identity documents with different verification levels
- **✅ Decentralized Verification**: Approved verifiers can validate identity documents
- **🎫 Access Tokens**: Create temporary access tokens for specific parties
- **🔗 dApp Integration**: Register and approve dApps for identity verification access
- **⚡ Permission Management**: Grant granular permissions to dApps with expiration
- **🛡️ Security**: Built-in access controls and expiration mechanisms

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new kyc-identity-system
cd kyc-identity-system
```

Copy the contract code into `contracts/Decentralized-KYC-Identity-System.clar`

## 📖 Usage

### For Users

#### 1️⃣ Submit Identity
```clarity
(contract-call? .Decentralized-KYC-Identity-System submit-identity document-hash verification-level)
```
- `document-hash`: SHA256 hash of identity document
- `verification-level`: 1 (basic), 2 (standard), 3 (premium)

#### 2️⃣ Create Access Token
```clarity
(contract-call? .Decentralized-KYC-Identity-System create-access-token granted-to access-level duration)
```

#### 3️⃣ Grant dApp Permission
```clarity
(contract-call? .Decentralized-KYC-Identity-System grant-dapp-permission dapp-principal permission-level duration)
```

### For Verifiers

#### Verify Identity
```clarity
(contract-call? .Decentralized-KYC-Identity-System verify-identity user-principal approved)
```

### For dApps

#### 1️⃣ Register dApp
```clarity
(contract-call? .Decentralized-KYC-Identity-System register-dapp "dApp Name")
```

#### 2️⃣ Verify Access Token
```clarity
(contract-call? .Decentralized-KYC-Identity-System verify-access-token token-id)
```

## 🔍 Read-Only Functions

- `get-identity`: Retrieve user identity data
- `get-verifier`: Get verifier information
- `get-access-token`: Fetch access token details
- `is-identity-verified`: Check if user is verified
- `get-verification-fee`: Current verification fee
- `get-access-token-price`: Current token price

## 💰 Fees

- **Verification Fee**: 1 STX (configurable)
- **Access Token Price**: 0.5 STX (configurable)

## 🔒 Security Features

- Owner-only administrative functions
- Time-based expiration for identities and tokens
- Reputation system for verifiers
- Access level controls
- Token revocation capabilities

## 🏗️ Contract Architecture

### Data Structures

- **Identities**: User verification data with status and expiration
- **Verifiers**: Approved entities that can verify identities
- **Access Tokens**: Temporary access grants with specific permissions
- **dApp Registrations**: Registered applications with approval status
- **User Permissions**: Granular permissions granted to dApps

### Verification Levels

- **Level 1**: Basic verification
- **Level 2**: Standard verification  
- **Level 3**: Premium verification

### Status Codes

- **0**: Pending verification
- **1**: Rejected
- **2**: Approved

## 🧪 Testing

```bash
clarinet test
```

## 📝 License

MIT License

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

---

Built with ❤️ for the decentralized web
```

## Git Commit Message

```
feat: implement decentralized KYC identity verification system with access tokens and dApp permissions
```

## GitHub Pull Request Title

```
🔐 Add Decentralized KYC Identity System with Access Token Management
```

## GitHub Pull Request Description

```markdown
## 📋 Summary

This PR introduces a comprehensive decentralized KYC identity verification system that allows users to verify their identity once and share proof with multiple dApps through secure access tokens and granular permissions.

## ✨ Features Added

- **Identity Management**: Submit and verify identity documents with multiple verification levels
- **Verifier Network**: Decentralized verification system with reputation scoring
- **Access Tokens**: Create temporary, revocable access tokens for specific parties
- **dApp Integration**: Registration and approval system for decentralized applications
- **Permission System**: Granular permission management with expiration controls
- **Security Controls**: Built-in access controls, expiration mechanisms, and fee management

## 🔧 Technical Details

- **Contract Size**: 150+ lines of Clarity code
- **Data Structures**: 5 comprehensive maps for managing identities,
