# 🌾 Decentralized Agricultural Co-op Fund

A blockchain-based cooperative treasury system that enables farmers to pool resources and access funds based on weather conditions and community voting.

## 📋 Overview

The Agricultural Co-op Fund is a Clarity smart contract that creates a decentralized financial support system for farmers. It allows farmers to:

- 👨‍🌾 Register as cooperative members
- 💰 Contribute to a shared treasury
- 📝 Request funds for agricultural needs
- 🗳️ Vote on fund allocation decisions
- 🌦️ Receive weather-adjusted funding amounts

## ✨ Features

### Core Functionality
- **Farmer Registration**: Complete member onboarding system
- **Treasury Management**: Pooled resource management with STX tokens
- **Democratic Voting**: Community-driven fund allocation decisions
- **Weather Integration**: Dynamic funding based on weather conditions
- **Emergency Controls**: Owner-controlled emergency mechanisms

### Weather Conditions 🌤️
The contract includes built-in weather multipliers:
- 🌵 **Drought**: 150% funding (severe need)
- 🌊 **Flood**: 130% funding (high need)
- ⛈️ **Storm**: 120% funding (moderate need)
- ☀️ **Normal**: 100% funding (standard)
- 🌱 **Optimal**: 80% funding (reduced need)

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js for testing (optional)

### Installation

1. **Clone the repository**
```bash
git clone <repository-url>
cd agricultural-coop-fund
```

2. **Verify contract compilation**
```bash
clarinet check
```

3. **Run tests** (optional)
```bash
npm install
npm test
```

## 📖 Contract Functions

### 🔐 Public Functions

#### Farmer Management
- **`register-farmer`** - Register as a cooperative member
- **`contribute-to-treasury`** - Add STX to the shared treasury

#### Fund Requests
- **`create-fund-request`** - Submit a funding request
- **`vote-on-request`** - Vote on pending requests
- **`execute-request`** - Execute approved requests

#### Admin Functions (Owner Only)
- **`emergency-withdraw`** - Emergency fund withdrawal
- **`update-weather-multiplier`** - Modify weather conditions
- **`deactivate-farmer`** - Remove farmer from coop
- **`update-voting-parameters`** - Adjust voting rules
- **`transfer-ownership`** - Change contract ownership

### 👁️ Read-Only Functions

#### Information Retrieval
- **`get-total-treasury`** - Current treasury balance
- **`get-farmer-count`** - Total registered farmers
- **`get-farmer-info`** - Detailed farmer information
- **`get-fund-request`** - Request details
- **`get-request-status`** - Current request status
- **`is-farmer`** - Check farmer registration
- **`has-voted`** - Check voting status
- **`get-voting-info`** - Detailed voting information

## 💡 Usage Examples

### 1. Register as a Farmer 👨‍🌾
```clarity
(contract-call? .agricultural-fund register-farmer "Iowa, USA" u100)
```
*Parameters: location (string), farm-size (uint)*

### 2. Contribute to Treasury 💰
```clarity
(contract-call? .agricultural-fund contribute-to-treasury u1000000)
```
*Amount in micro-STX (1 STX = 1,000,000 micro-STX)*

### 3. Create Fund Request 📝
```clarity
(contract-call? .agricultural-fund create-fund-request 
  u500000 
  "Seeds for spring planting" 
  "drought")
```
*Parameters: amount, purpose, weather-condition*

### 4. Vote on Request 🗳️
```clarity
(contract-call? .agricultural-fund vote-on-request u1 true)
```
*Parameters: request-id, vote-for (true/false)*

### 5. Execute Request ✅
```clarity
(contract-call? .agricultural-fund execute-request u1)
```
*Execute after voting period ends*

## 🏗️ Contract Architecture

### Data Structures

#### Farmers Map 👥
```clarity
{
  registered-at: uint,
  total-contributed: uint,
  location: string-ascii,
  farm-size: uint,
  active: bool
}
```

#### Fund Requests Map 📊
```clarity
{
  farmer: principal,
  amount: uint,
  purpose: string-ascii,
  weather-condition: string-ascii,
  created-at: uint,
  voting-ends-at: uint,
  votes-for: uint,
  votes-against: uint,
  status: string-ascii,
  executed: bool
}
```

### Voting Mechanism 🗳️
- **Voting Duration**: 144 blocks (~24 hours)
- **Required Votes**: 50% + 1 of active farmers
- **Weather Adjustment**: Applied during execution
- **One Vote per Farmer**: Prevents voting manipulation

## ⚠️ Error Codes

| Code | Description |
|------|-------------|
| 100 | Unauthorized access |
| 101 | Already registered farmer |
| 102 | Not a registered farmer |
| 103 | Insufficient treasury funds |
| 104 | Invalid amount |
| 105 | Request not found |
| 106 | Already voted on request |
| 107 | Voting period ended |
| 108 | Request not active |
| 109 | Invalid recipient |
| 110 | Invalid weather data |

## 🛡️ Security Features

- **Access Control**: Role-based permissions
- **Input Validation**: Comprehensive parameter checking
- **State Management**: Consistent data updates
- **Emergency Controls**: Owner-controlled safety mechanisms
- **Vote Integrity**: Single vote per farmer per request

## 🧪 Testing

The contract includes comprehensive test coverage for:
- Farmer registration and management
- Treasury operations
- Fund request lifecycle
- Voting mechanisms
- Weather condition handling
- Error conditions

Run tests with:
```bash
npm test
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For questions or support:
- Create an issue in the repository
- Review the contract documentation
- Check the test files for usage examples

---

**Built with ❤️ for the farming community** 🌾