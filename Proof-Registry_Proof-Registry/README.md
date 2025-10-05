# IP Registry: Decentralized Intellectual Property Protection System Contract

## Overview

The IP Registry is a decentralized intellectual property protection system built on the Stacks blockchain using Clarity smart contracts. It enables creators to establish timestamped proof of creation through cryptographic hashing, providing an immutable record of ownership and authenticity for digital assets.

## Features

- **Cryptographic Proof of Creation**: Register intellectual property with SHA-256 hash verification
- **Timestamped Registration**: Automatic block height recording for temporal proof
- **Ownership Management**: Transfer ownership of registered IP assets
- **Metadata Support**: Attach and update URI-based metadata to registrations
- **Duplicate Prevention**: Hash-based indexing prevents duplicate content registration
- **Status Control**: Activate or deactivate registrations as needed
- **Batch Registration**: Register up to three assets in a single transaction
- **Administrative Controls**: Fee management and status override capabilities

## Core Functionality

### Registration

Register a new intellectual property asset by providing a 32-byte cryptographic hash and metadata URI. Each registration requires a configurable fee and returns a unique asset identifier.

### Ownership Transfer

Current owners can transfer their IP assets to other principals. Transfers are only permitted for active registrations and maintain the original creator information.

### Metadata Management

Owners can update the metadata URI associated with their registrations, allowing for flexible content management while preserving the immutable hash proof.

### Verification

The contract provides multiple verification methods to check hash authenticity, registration status, and ownership information.

## Data Structure

Each IP registration contains:

- **Asset ID**: Unique sequential identifier
- **Original Creator**: Principal who first registered the asset
- **Current Owner**: Principal with current ownership rights
- **Registration Block Height**: Blockchain height at registration time
- **Cryptographic Hash**: 32-byte content hash (SHA-256)
- **Metadata Location**: UTF-8 string URI (max 256 characters)
- **Active Status**: Boolean flag indicating registration validity

## Public Functions

### Administrative Functions

- `reassign-administrator`: Transfer administrative control to a new principal
- `modify-registration-fee`: Update the registration fee amount

### Registration Functions

- `create-ip-registration`: Register a single IP asset
- `register-multiple-assets`: Register up to three assets in one transaction

### Management Functions

- `execute-ownership-transfer`: Transfer asset ownership to another principal
- `modify-asset-metadata`: Update the metadata URI for an asset
- `toggle-registration-status`: Activate or deactivate a registration

### Query Functions

- `fetch-registration-fee`: Get current registration fee
- `fetch-administrator-address`: Get contract administrator
- `fetch-asset-owner`: Get current owner of an asset
- `fetch-original-creator`: Get original creator of an asset
- `fetch-complete-asset-record`: Get full registration details
- `validate-asset-hash`: Verify if a hash matches the registered hash
- `check-hash-registration-status`: Check if a hash is already registered
- `lookup-asset-by-hash`: Find asset ID by content hash
- `check-registration-active-status`: Check if registration is active
- `fetch-total-registered-count`: Get total number of registrations

## Error Codes

- `u1000`: Unauthorized access
- `u1001`: Invalid hash length (must be 32 bytes)
- `u1002`: Empty hash value
- `u1003`: Duplicate hash entry
- `u1004`: IP record not found
- `u1005`: Invalid IP identifier
- `u1006`: IP ID exceeds range
- `u1007`: Not administrator
- `u1008`: Registration revoked
- `u1009`: Array length mismatch
- `u1010`: Batch limit exceeded
- `u1011`: Registration failed
- `u1012`: Invalid principal
- `u1013`: Invalid fee
- `u1014`: Empty metadata
- `u1015`: Maximum fee exceeded

## Events

The contract emits events for key operations:

- **ip-registered**: New asset registration
- **ip-transferred**: Ownership transfer
- **ip-updated**: Metadata update
- **ip-status-changed**: Status modification

## Usage Example

### Registering an IP Asset

```clarity
(contract-call? .ip-registry create-ip-registration 
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
  u"https://metadata.example.com/asset1.json")
```

### Transferring Ownership

```clarity
(contract-call? .ip-registry execute-ownership-transfer 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Verifying a Hash

```clarity
(contract-call? .ip-registry validate-asset-hash 
  u1 
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890)
```

## Security Considerations

- All hash values must be exactly 32 bytes in length
- Zero hashes are not permitted
- Only current owners can transfer or modify their assets
- Administrator can override status flags for moderation purposes
- Registration fees are transferred to the contract
- Principal validation prevents zero-address interactions

## Configuration

- **Default Registration Fee**: 1,000,000 microSTX (1 STX)
- **Maximum Registration Fee**: 1,000,000,000 microSTX (1,000 STX)
- **Maximum Metadata Length**: 256 UTF-8 characters
- **Batch Registration Limit**: 3 assets per transaction