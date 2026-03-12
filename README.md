## Overview

FaithFund is a decentralized church treasury system that enables:
- **Transparent Donations**: Members can donate STX tokens with full transparency
- **Aid Request Management**: Community members can request financial aid
- **Democratic Approval**: Church leadership can approve/deny aid requests
- **Automatic Distribution**: Approved aid is automatically distributed to recipients
- **Financial Transparency**: All transactions are recorded on-chain for accountability

## Features

### Core Functionality
- 💰 **Donation System**: Accept and track STX donations from church members
- 🆘 **Aid Requests**: Allow members to submit aid requests with descriptions
- ✅ **Approval Workflow**: Church administrators can approve or deny requests
- 📊 **Treasury Management**: Track total funds, distributed amounts, and balances
- 🔍 **Transparency**: All transactions visible on blockchain
- 👥 **Member Management**: Register and manage church members
- 🏛️ **Administrative Controls**: Multi-admin system for governance

### Smart Contract Features
- Member registration and verification
- Donation tracking with donor information
- Aid request submission with purpose and amount
- Admin approval/denial system
- Automatic fund distribution
- Treasury balance management
- Event logging for all major actions

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Stacks wallet for testing
- Node.js (for testing framework)

### Installation
1. Clone this repository
2. Navigate to the project directory
3. Run `clarinet check` to verify contract syntax
4. Use `clarinet console` to interact with contracts locally

### Usage

#### For Church Members
1. Register as a member using `register-member`
2. Make donations using `donate`
3. Submit aid requests using `request-aid`
4. Check aid request status

#### For Administrators
1. Review pending aid requests
2. Approve or deny requests using `approve-aid` or `deny-aid`
3. Monitor treasury balance and distributions
4. Add/remove other administrators

## Contract Structure

### Main Contract: `church-treasury`
- **Data Storage**: Members, donations, aid requests, treasury balance
- **Public Functions**: Registration, donations, aid requests, approvals
- **Read-Only Functions**: Balance queries, request status, member verification
- **Administrative Functions**: Admin management, request approvals

### Key Data Types
- **Member**: Principal address and registration timestamp
- **Donation**: Amount, donor, timestamp, purpose (optional)
- **Aid Request**: Recipient, amount, purpose, status, timestamps
- **Treasury**: Total balance, total donated, total distributed

## Security Features

- Only registered members can make donations or request aid
- Multi-admin system prevents single point of failure
- Aid distribution requires explicit admin approval
- All state changes emit events for transparency
- Input validation and error handling throughout

## Development

### Testing
```bash
clarinet test
```

### Local Development
```bash
clarinet console
```

### Contract Validation
```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly with `clarinet check`
5. Submit a pull request

## License

This project is built for the church community and is open source.

## Contact

Built with ❤️ for transparent church financial management.