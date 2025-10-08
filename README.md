# ChainSeal - Bitcoin-Secured Digital Asset Registry

**ChainSeal** is a smart contract protocol built on the Stacks blockchain that provides **permanent cryptographic timestamping**, **attestation management**, and **zero-knowledge anchored verification** for digital documents. It leverages **Bitcoin's proof-of-work finality** via Stacks to establish **immutable, tamper-proof records** for document integrity and auditability.

---

## 🔒 Key Features

- **Bitcoin Finality**: All attestations are timestamped and secured by Bitcoin through Stacks' Proof-of-Transfer (PoX) consensus.
- **Tamper-Proof Attestations**: Create and verify document proofs using SHA-256 hashes.
- **Audit-Friendly Design**: Retrieve attestation history, user stats, and verification metrics.
- **Zero-Knowledge Friendly**: Architecture accommodates confidential proofs using off-chain ZK protocols.
- **Owner-Controlled Protocol Upgrades**: Versioning allows controlled protocol evolution.

---

## 🧠 System Overview

ChainSeal enables issuers to **bind a document's cryptographic hash** to a recipient identity (principal) on-chain, creating a time-anchored attestation. Verifiers can later **prove document integrity** by submitting a matching hash, incrementing audit trails without exposing document contents.

Each attestation is:

- Immutable once created
- Bound to both the issuer and recipient
- Indexed by content hash for efficient lookup and audit

Bitcoin serves as the final settlement layer, indirectly anchoring attestations via Stacks.

---

## 📐 Contract Architecture

The protocol is implemented entirely in Clarity, the smart contract language for the Stacks blockchain. It includes robust validation, error handling, and indexing mechanisms.

### Constants

| Constant Name | Description |
|---------------|-------------|
| `ERR_*`       | Defined protocol error codes for validation failures |
| `CONTRACT_OWNER` | Contract administrator (deployer or designated address) |
| `BURN_ADDRESS`   | Invalid address used for sanity checks against misuse |

### State Variables

| Variable | Type | Description |
|----------|------|-------------|
| `attestation-counter` | `uint` | Global counter for issued attestations |
| `protocol-version` | `uint` | Current version of the ChainSeal protocol |

### Storage Maps

#### `attestations`

Stores attestation metadata:

```clarity
{ attestation-id } => {
  issuer: principal,
  subject: principal,
  content-hash: (buff 32),
  created-at: uint,
  block-height: uint,
  is-verified: bool
}
````

#### `user-stats`

Tracks per-user attestation counts:

```clarity
{ user: principal } => { total-attestations: uint }
```

#### `hash-index`

Indexes content hashes to attestations and verification metadata:

```clarity
{ content-hash: (buff 32) } => {
  attestation-id: uint,
  verification-count: uint
}
```

---

## 🔧 Public Functions

### `create-attestation(subject, content-hash)`

Creates a new attestation, anchoring a document hash to the blockchain.

- Rejects self-issued attestations.
- Validates 32-byte hash length and principal.
- Updates global and per-user state.
- Returns unique attestation ID.

### `verify-attestation(attestation-id, provided-hash)`

Confirms that a document matches a stored attestation.

- Compares `provided-hash` with stored `content-hash`.
- Sets `is-verified` to `true` on match.
- Increments verification count.

### `update-protocol-version(new-version)`

Allows the contract owner to upgrade the protocol version.

- Ensures monotonic version increases.
- Restricted to contract owner.

---

## 🔍 Read-Only Functions

| Function                       | Description                                    |
| ------------------------------ | ---------------------------------------------- |
| `get-attestation(id)`          | Retrieves the full record for an attestation   |
| `get-user-stats(user)`         | Returns total attestations created by a user   |
| `get-total-attestations()`     | Returns global attestation count               |
| `get-protocol-version()`       | Returns current active protocol version        |
| `hash-exists(hash)`            | Returns true if the hash is already registered |
| `get-verification-count(hash)` | Returns number of times a hash was verified    |

---

## 🔐 Validation & Security

- **Principal Validation**: Ensures valid user addresses (not burn addresses).
- **Hash Validation**: Enforces fixed-size SHA-256 hash input (32 bytes).
- **Replay Resistance**: Unique attestation ID per creation, prevents duplicate state entries.
- **Ownership Protection**: Only contract owner may change protocol version.
- **No Document Storage**: Only hashes are stored, keeping document content confidential and minimizing data exposure.

---

## 🪙 Bitcoin Anchoring via Stacks

All attestations are timestamped using `stacks-block-height`, inheriting Bitcoin's settlement guarantees via Stacks' PoX consensus. This anchors each entry with:

- **Temporal Finality**: Block height acts as immutable timestamp.
- **Decentralized Trust**: Proofs secured by the most decentralized network.

---

## 📂 Suggested Off-Chain Integrations

- **Zero-Knowledge Proofs**: Prove document possession without revealing contents.
- **Timestamp Auditors**: Independently validate hash inclusion and block height.
- **Enterprise PKI Systems**: Extend attestations to include certificates or digital signatures.
- **Data Anchoring Services**: Link data registries, legal contracts, or archival systems.

---

## ✅ Example Use Cases

- **Notarized Document Proofs**
- **Digital Artwork Timestamping**
- **Supply Chain Certificate Verification**
- **Academic Credential Anchoring**
- **Confidential Compliance Trails**

---

## 📄 License

MIT License. See [LICENSE](./LICENSE) for details.
