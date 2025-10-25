# Community Solar Subscription

A blockchain-based community solar program that enables renters and those without suitable roofs to subscribe to shared solar installations. This system democratizes access to clean energy by allowing multiple participants to benefit from a shared solar array.

## Overview

This project implements a decentralized community solar subscription platform on the Stacks blockchain using Clarity smart contracts. It provides transparent, trustless management of solar subscriptions, production tracking, and savings calculation.

## Key Features

### Subscription Management
- Flexible subscription enrollment with minimum commitment periods
- Clear cancellation terms and conditions
- Dynamic subscription sizing based on energy needs
- Waitlist management for capacity planning
- Subscription transfer capabilities across service territories

### Virtual Net Metering
- Automated allocation of solar array output to subscribers
- Bill credit generation from solar production
- Transparent credit application to utility bills
- Fair distribution based on subscription size

### Financial Benefits
- Group purchasing power for lower electricity rates
- Transparent savings calculation vs. standard utility rates
- Long-term cost projections with utility rate inflation modeling
- Renewable Energy Certificate (REC) handling

### Transparency & Impact
- Real-time solar production reporting
- Environmental impact tracking (carbon emissions avoided)
- Equivalent environmental benefits calculation (trees planted)
- Complete audit trail of all transactions

## Smart Contracts

### 1. subscription-allocator
Manages the core subscription lifecycle and solar output allocation:
- Subscriber enrollment and management
- Minimum commitment period enforcement
- Virtual net metering implementation
- Solar array capacity allocation
- Waitlist management
- Subscription size adjustments
- Territory-based transfer handling
- Production reporting and transparency

### 2. savings-calculator
Handles financial calculations and utility integration:
- Savings calculation (solar credits vs. utility rates)
- Utility billing relationship management
- Solar REC allocation and aggregation
- Environmental impact reporting
- Group purchasing coordination
- Cost comparison analysis (community vs. rooftop solar)
- Long-term financial forecasting

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite

## Getting Started

### Prerequisites
- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet/installation))
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd community-solar-subscription

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Project Structure

```
community-solar-subscription/
├── contracts/
│   ├── subscription-allocator.clar
│   └── savings-calculator.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

## Usage

### Enrolling in Community Solar

Subscribers can enroll by specifying their desired allocation size and commitment period. The contract ensures capacity availability and manages waitlists when necessary.

### Tracking Production

All solar production data is recorded on-chain, providing complete transparency. Subscribers can view their allocated share and corresponding bill credits at any time.

### Calculating Savings

The savings calculator continuously compares community solar benefits against standard utility rates, providing real-time financial impact data.

### Managing Subscriptions

Subscribers can adjust their allocation size, transfer subscriptions when relocating, or cancel according to their commitment terms.

## Security Considerations

- All contracts implement proper access controls
- Subscription terms are enforced through blockchain immutability
- Financial calculations are transparent and verifiable
- No single point of failure in the subscription management system

## Environmental Impact

This system contributes to renewable energy adoption by:
- Removing barriers to solar access for renters and those without suitable properties
- Enabling collective solar investment
- Providing transparent carbon offset tracking
- Supporting distributed renewable energy generation

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## License

This project is part of a blockchain-based renewable energy initiative.

## Contact

For questions or support, please open an issue in the repository.

---

**Note**: This is a smart contract system deployed on the Stacks blockchain. Always verify contract addresses and test thoroughly before mainnet deployment.
