# ZK-Registry: Public Repository for Zero-Knowledge Proof Verification

A decentralized registry built on Stacks blockchain where anyone can publish, verify, and discover zero-knowledge proofs with integrated reputation tracking and quality assurance mechanisms.

## 🎯 Overview

ZK-Registry is an open, public repository designed to democratize access to zero-knowledge proofs by providing a trusted platform for sharing, verifying, and endorsing ZK implementations across multiple frameworks. The system incentivizes quality contributions through reputation scoring and verification rewards.

## ✨ Key Features

### 📚 **Proof Publication**
- Publish ZK proofs with complete metadata including verification keys and public parameters
- Support for multiple ZK frameworks (Circom, Arkworks, Bellman, Noir, RISC Zero)
- Framework-specific publication fees and complexity ratings

### 🔍 **Verification System**
- Community-driven verification with detailed notes and results
- Batch verification capabilities for efficiency
- Verification rewards for quality contributions
- Multi-signature verification requirements for reward claims

### ⭐ **Reputation & Endorsements**
- Contributor reputation tracking based on publications and verifications
- Entry endorsement system with ratings (1-10 scale)
- Verified contributor status for trusted members
- Contribution scoring and expertise tagging

### 🛡️ **Quality Control**
- Entry flagging system for problematic submissions
- Contributor banning mechanisms
- Registry-wide moderation controls
- Content validation and spam prevention

## 🏗️ Architecture

### Data Structures

#### Registry Entries
Each published proof contains:
- **Publisher information** and framework type
- **Cryptographic data** (proof hash, verification key, public parameters)
- **Metadata** (title, description, publication date)
- **Community metrics** (verification count, endorsement score)
- **Status flags** (flagged, last verified)

#### Contributors
Community members have profiles tracking:
- **Identity** (display name, expertise tags)
- **Activity** (entries published, verifications performed)
- **Reputation** (points, contribution score, verification status)
- **Status** (verified contributor, banned status)

#### Verification Records
Each verification includes:
- **Results** (pass/fail with detailed notes)
- **Context** (timestamp, verifier reputation)
- **Traceability** (immutable verification history)

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for publication fees
- Understanding of zero-knowledge proof concepts

### Framework Support

| Framework | Publication Fee | Verification Reward | Complexity Level |
|-----------|----------------|-------------------|------------------|
| Circom    | 0.15 STX      | 0.05 STX         | 5/10            |
| Arkworks  | 0.20 STX      | 0.06 STX         | 7/10            |
| Bellman   | 0.18 STX      | 0.055 STX        | 6/10            |
| Noir      | 0.16 STX      | 0.052 STX        | 5/10            |
| RISC Zero | 0.22 STX      | 0.065 STX        | 8/10            |

### Basic Usage

#### 1. Register as Contributor
```clarity
(register-as-contributor 
  "Your Display Name" 
  (list "zk-snarks" "cryptography" "solidity")
)
```

#### 2. Publish a Proof
```clarity
(publish-proof-entry
  "circom"                    ;; framework-type
  0x1234...                   ;; proof-hash
  0xabcd...                   ;; public-parameters
  0x5678...                   ;; verification-key
  "Privacy-Preserving Vote"   ;; entry-title
  "ZK proof for anonymous voting system"  ;; description
)
```

#### 3. Verify an Entry
```clarity
(verify-registry-entry
  u1                         ;; entry-id
  true                       ;; verification-result
  "Successfully verified with test vectors"  ;; notes
)
```

#### 4. Endorse Quality Work
```clarity
(endorse-entry
  u1                         ;; entry-id
  u2                         ;; endorsement-type (2=innovative)
  u9                         ;; rating-score (1-10)
  "Excellent documentation and clear code"  ;; comment
)
```

## 📊 Reputation System

### Earning Reputation Points
- **Publishing proofs**: +1 point per publication
- **Verifying entries**: +2 points per verification
- **Quality contributions**: Additional curator bonuses

### Endorsement Types
1. **Useful** (u1): Practical applications and implementations
2. **Innovative** (u2): Novel approaches and techniques
3. **Well-documented** (u3): Clear explanations and examples

### Verification Status
- **New contributors**: Start with 10 reputation points
- **Verified contributors**: Manually approved by curators
- **Banned contributors**: Blocked from all activities

## 🔧 Query Functions

### Entry Information
```clarity
(get-registry-entry u1)           ;; Get complete entry details
(is-entry-verified u1)            ;; Check verification status
(get-verification-record u1 'SP1...) ;; Get specific verification
```

### Contributor Profiles
```clarity
(get-contributor-profile 'SP1...) ;; Get contributor statistics
(get-framework-info "circom")     ;; Get framework configuration
```

### System Status
```clarity
(get-publication-fee)             ;; Current publication fee
(get-next-entry-id)              ;; Next available entry ID
```

## 🛠️ Advanced Features

### Batch Operations
Verify multiple entries efficiently:
```clarity
(batch-verify-entries 
  (list u1 u2 u3)              ;; entry-ids
  (list true true false)       ;; verification-results
  "Batch verification notes"   ;; notes
)
```

### Content Management
Update your published entries:
```clarity
(update-entry-description u1 "Updated description with new features")
```

### Quality Control
Flag problematic entries (requires verified contributor status):
```clarity
(flag-entry u1)  ;; Flag for curator review
```

## 🎁 Incentive Mechanisms

### Verification Rewards
- Contributors earn STX rewards for successful verifications
- Rewards vary by framework complexity
- Minimum 3 verifications required for reward claims
- Automatic reward distribution upon claim

### Publication Incentives
- Framework-specific pricing encourages diverse contributions
- Higher complexity frameworks offer better verification rewards
- Reputation building through consistent quality contributions

## 🔐 Security & Governance

### Access Control
- **Registry Curator**: Full administrative privileges
- **Verified Contributors**: Enhanced moderation capabilities  
- **Community Members**: Publication and verification rights
- **Banned Users**: Blocked from all activities

### Moderation Features
- Entry flagging and review system
- Contributor verification and banning
- Registry-wide operation controls
- Fund management and fee adjustment

## 📈 Future Development

### Planned Features
- Advanced search and filtering capabilities
- Integration with popular ZK development tools
- Cross-chain proof verification support
- Automated testing and CI/CD integration
- Decentralized governance mechanisms

### Community Contributions
We welcome contributions in the following areas:
- Framework integrations and adapters
- UI/UX improvements for better accessibility
- Documentation and tutorial content
- Testing tools and verification utilities
- Governance proposal implementations

## 📄 License & Support

This project is open source and welcomes community contributions. For support, feature requests, or bug reports, please engage through the appropriate governance channels.

### Error Codes Reference
- `u600`: Permission denied
- `u601`: Entry not found
- `u602`: Invalid entry
- `u603`: Entry already exists
- `u604`: Insufficient balance
- `u605`: Contributor banned
- `u606`: Unsupported framework
