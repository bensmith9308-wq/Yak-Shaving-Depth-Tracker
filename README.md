# Yak-Shaving-Depth-Tracker

A Clarity smart contract system that tracks and measures developer productivity anti-patterns, specifically focusing on context-switching depth and task scope creep.

## Overview

The Yak-Shaving-Depth-Tracker is a blockchain-based tracking system designed to monitor and quantify common developer productivity challenges. The system measures two critical aspects of software development workflow:

1. **Context Switch Recursion Depth** - Tracks how many layers of distraction developers accumulate from their original task
2. **Timebox Violation Severity** - Monitors how estimated task durations evolve into significantly larger efforts

## Problem Statement

Developers frequently experience "yak shaving" - a situation where a simple task leads to increasingly complex prerequisite tasks, causing significant delays and context switching. This project provides an immutable, transparent way to track and analyze these patterns.

## Core Features

### Context Switch Tracking
- Records the depth of context switches from an original task
- Tracks resources opened during task execution (tabs, documentation, issues)
- Maintains a history of distraction chains
- Provides metrics on focus degradation

### Timebox Violation Monitoring
- Compares estimated vs actual task duration
- Calculates severity indices for scope creep
- Records architectural changes that emerged from simple fixes
- Documents scope expansion patterns

## Architecture

The system consists of two independent smart contracts:

1. **context-switch-recursion-depth** - Manages context switching metrics and distraction tracking
2. **timebox-violation-severity-index** - Handles time estimation accuracy and scope creep analysis

Both contracts operate independently without cross-contract calls, ensuring simplicity and reliability.

## Use Cases

- **Individual Developers**: Track personal productivity patterns and identify yak-shaving triggers
- **Development Teams**: Analyze team-wide context switching patterns
- **Project Managers**: Quantify scope creep and improve estimation accuracy
- **Research**: Study developer workflow patterns at scale

## Smart Contract Features

### Security
- Principal-based access control
- Read-only data queries
- Immutable historical records
- No external dependencies

### Data Integrity
- Blockchain-backed persistence
- Transparent audit trail
- Cryptographic verification
- Tamper-proof metrics

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/bensmith9308-wq/Yak-Shaving-Depth-Tracker.git

# Navigate to project directory
cd Yak-Shaving-Depth-Tracker

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing

```bash
# Run contract tests
npm test

# Check contract validity
clarinet check
```

## Contract Interactions

### Recording Context Switches
Track when a developer opens new contexts (tabs, documentation, issues) while working on a task.

### Recording Timebox Violations
Document when tasks exceed their estimated duration and measure the severity of the overrun.

### Querying Metrics
Retrieve historical data about context switching patterns and time estimation accuracy.

## Project Structure

```
Yak-Shaving-Depth-Tracker/
├── contracts/              # Clarity smart contracts
├── tests/                  # Contract tests
├── settings/               # Network configurations
├── Clarinet.toml          # Clarinet configuration
├── package.json           # Node.js dependencies
└── README.md              # This file
```

## Development Workflow

1. Main branch contains initialization files and documentation
2. Development branch contains active contract development
3. All contracts undergo syntax validation before merging
4. Pull requests require comprehensive descriptions

## Contributing

This project follows a structured development workflow:
- Main branch: stable releases and documentation
- Development branch: active feature development
- All changes require pull requests with detailed descriptions

## License

MIT License - See LICENSE file for details

## Authors

- GitHub: [@bensmith9308-wq](https://github.com/bensmith9308-wq)
- Co-Authored-By: Warp <agent@warp.dev>

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

## Contact

For questions or suggestions, please open an issue on GitHub.

---

*Measuring the unmeasurable: How deep does your yak shaving go?*
