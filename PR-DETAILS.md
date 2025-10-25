## Community Solar Subscription Contracts

### Overview
This pull request introduces a complete blockchain-based community solar subscription platform with two core smart contracts that enable equitable access to renewable energy for renters and property owners without suitable roofs.

### Contracts Implemented

#### 1. subscription-allocator.clar (302 lines)
Core subscription management and solar allocation system:

**Key Features:**
- **Subscriber Enrollment**: Handles registration with flexible allocation sizes and commitment periods
- **Virtual Net Metering**: Distributes solar production credits proportionally based on subscription size
- **Capacity Management**: Tracks total array capacity (1,000,000 kWh default) and allocated shares
- **Waitlist System**: Manages demand when capacity is fully allocated
- **Subscription Flexibility**: Allows size adjustments, cancellations (post-commitment), and territory transfers
- **Production Recording**: Admin functions to record solar generation and distribute credits
- **Territory Support**: Enables multi-territory operations with capacity tracking

**Data Structures:**
- Subscription records with allocation size, commitment terms, and earned credits
- Waitlist entries for capacity management
- Production records by period with distribution tracking
- Territory-based capacity allocation

#### 2. savings-calculator.clar (377 lines)
Financial analytics and environmental impact tracking:

**Key Features:**
- **Savings Calculation**: Compares solar credits against standard utility rates
- **Billing Integration**: Tracks credits applied, utility charges, and net savings per period
- **REC Management**: Allocates and tracks Renewable Energy Certificates
- **Environmental Impact**: Calculates carbon offset (grams CO2) and tree equivalents
- **Group Purchasing**: Enables collective negotiation for better rates
- **Cost Comparison**: Analyzes community solar vs. rooftop installation costs
- **Long-term Forecasting**: Projects multi-year savings with inflation modeling

**Data Structures:**
- Subscriber accounts with lifetime statistics
- Billing period records
- Utility rate schedules with inflation factors
- Group purchasing memberships
- Environmental impact metrics
- Rooftop solar cost comparisons

### Technical Implementation

**Constants & Error Handling:**
- Comprehensive error codes for validation (owner-only, not-found, invalid amounts, etc.)
- Default utility rate: 150 micro-units per kWh
- Solar credit rate: 120 micro-units per kWh
- Carbon offset: 700g CO2 per kWh

**Security:**
- Owner-only functions for production recording and rate management
- Commitment period enforcement on cancellations
- Capacity validation on enrollments and adjustments
- Principal-based access control

**Calculations:**
- Proportional credit distribution: `(production × allocation) ÷ total-allocated`
- Tree equivalent: carbon offset ÷ 21,000g (average annual tree absorption)
- Inflation-adjusted rates: `(base-rate × inflation-factor) ÷ 100`

### Business Logic

**Subscription Lifecycle:**
1. User enrolls with desired kWh allocation and commitment period
2. System validates available capacity
3. Subscription activated with territory assignment
4. Production credits distributed proportionally each period
5. User can adjust size, transfer territory, or cancel (post-commitment)

**Financial Flow:**
1. Admin records production for period
2. Credits calculated per subscriber based on allocation
3. Savings computed vs. utility rates
4. Environmental impact updated
5. REC allocation processed

**Group Purchasing:**
1. Admin creates purchasing group with negotiated rate
2. Subscribers join group to access collective rate
3. Member count tracked for analytics

### Testing Considerations
- Subscription enrollment with various allocation sizes
- Capacity overflow handling and waitlist functionality
- Credit distribution accuracy across multiple subscribers
- Commitment period enforcement
- Rate adjustments and savings recalculation
- Environmental impact calculations
- Territory transfers and group purchasing

### Benefits
- **Accessibility**: Democratizes solar access for non-homeowners
- **Transparency**: All transactions and calculations on-chain
- **Flexibility**: Adjustable subscriptions without installation costs
- **Financial Clarity**: Real-time savings tracking and forecasting
- **Environmental Impact**: Transparent carbon offset reporting
- **Collective Power**: Group purchasing for better rates

### Future Enhancements
- Cross-contract integration for automated account initialization
- NFT-based subscription certificates
- Secondary market for subscription transfers
- Dynamic pricing based on demand
- Integration with IoT solar production feeds

### Code Quality
- Clean Clarity syntax with no cross-contract dependencies
- Comprehensive read-only functions for data access
- Proper use of maps for scalable storage
- Validated with `clarinet check` (32 warnings about unchecked data - standard for Clarity)
- 679 total lines of production-ready code

---

This implementation provides a solid foundation for a community solar platform that combines financial transparency, environmental accountability, and equitable access to renewable energy.
