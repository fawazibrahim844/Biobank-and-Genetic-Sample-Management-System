# Biobank and Genetic Sample Management System

A comprehensive blockchain-based system for managing genetic research participation, biological samples, and regulatory compliance using Clarity smart contracts.

## Overview

This system provides a secure, transparent, and compliant platform for biobank operations, enabling:

- **Consent Management**: Secure tracking of participant consent with granular permissions
- **Sample Tracking**: Complete lifecycle management from collection to analysis
- **Data Sharing**: Secure inter-institutional data sharing with privacy controls
- **Compensation**: Transparent participant compensation tracking
- **Regulatory Compliance**: Built-in compliance monitoring and reporting

## Architecture

The system consists of five interconnected Clarity smart contracts:

### 1. Consent Management Contract (`consent-manager.clar`)
- Manages participant consent and privacy preferences
- Tracks consent versions and updates
- Handles consent withdrawal and data deletion requests
- Provides granular permission controls for different research types

### 2. Sample Tracking Contract (`sample-tracker.clar`)
- Tracks biological samples from collection through disposal
- Records sample metadata, location, and processing history
- Manages sample quality and integrity data
- Provides chain of custody documentation

### 3. Data Sharing Contract (`data-sharing.clar`)
- Facilitates secure data sharing between research institutions
- Implements access controls and usage restrictions
- Tracks data access and usage for audit purposes
- Manages data sharing agreements and permissions

### 4. Compensation Management Contract (`compensation-manager.clar`)
- Tracks participant compensation for research participation
- Manages payment schedules and disbursements
- Provides transparent compensation history
- Handles tax reporting and compliance requirements

### 5. Regulatory Compliance Contract (`regulatory-compliance.clar`)
- Monitors compliance with research regulations (IRB, HIPAA, GDPR)
- Tracks audit trails and regulatory reporting
- Manages compliance alerts and notifications
- Provides regulatory dashboard and reporting tools

## Key Features

### Privacy and Security
- Zero-knowledge proofs for sensitive data
- Encrypted metadata storage
- Granular access controls
- Audit trail immutability

### Regulatory Compliance
- HIPAA compliance for health data
- GDPR compliance for EU participants
- IRB approval tracking
- Automated compliance monitoring

### Transparency
- Immutable audit trails
- Transparent compensation tracking
- Open research data sharing
- Participant data ownership

### Interoperability
- Standard data formats
- API integration capabilities
- Cross-institutional compatibility
- Legacy system integration

## Data Types

### Participant
- Unique identifier (principal)
- Consent status and preferences
- Demographic information (encrypted)
- Participation history

### Sample
- Unique sample identifier
- Sample type and metadata
- Collection and processing history
- Current location and status
- Quality metrics

### Research Project
- Project identifier and metadata
- IRB approval status
- Data usage permissions
- Participant enrollment

### Institution
- Institution identifier
- Certification status
- Data sharing agreements
- Compliance history

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js 18+ for testing
- Stacks wallet for deployment

### Installation
\`\`\`bash
# Clone the repository
git clone <repository-url>
cd biobank-clarity

# Install dependencies
npm install

# Run tests
npm test

# Deploy contracts (testnet)
clarinet deploy --testnet
\`\`\`

### Testing
The system includes comprehensive tests using Vitest:
\`\`\`bash
# Run all tests
npm test

# Run specific test suite
npm test consent-manager
npm test sample-tracker
npm test data-sharing
npm test compensation-manager
npm test regulatory-compliance
\`\`\`

## Usage Examples

### Registering a Participant
```clarity
(contract-call? .consent-manager register-participant 
  {
    consent-version: u1,
    research-types: (list "genomics" "clinical"),
    data-sharing: true,
    contact-preferences: "email"
  })
