# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is the Flow Debug Logger (FDL) - a Salesforce application designed to capture, visualize, and debug Salesforce Flow executions. The project targets Salesforce Admins and Developers and provides detailed variable tracking and error diagnostics for Flow debugging.

## Development Environment

- **Org Type:** Agentforce Dev Org (NOT scratch org)
- **Org Alias:** myDevOrg  
- **Source Tracking:** Disabled (Dev Org limitation)
- **API Version:** 64.0
- **Deployment Method:** `sf project deploy start` (not push/pull)

## Common Commands

### Building and Testing
```bash
# Lint JavaScript code (Aura/LWC)
npm run lint

# Run LWC unit tests
npm run test
npm run test:unit:watch    # Watch mode
npm run test:unit:debug    # Debug mode
npm run test:unit:coverage # With coverage

# Format code
npm run prettier
npm run prettier:verify    # Check formatting without changes
```

### Salesforce Operations
```bash
# Deploy to org (use this instead of push/pull)
sf project deploy start

# Deploy specific metadata
sf project deploy start --metadata ApexClass:FDL_FlowDebugController

# Run Apex tests
sf apex run test --test-suite FDL_TestSuite
sf apex run test --class-names FDL_FlowDebugController_Test

# Create scratch org (if needed for testing)
sf org create scratch --definition-file config/project-scratch-def.json --alias testorg

# Execute anonymous Apex
sf apex run --file scripts/apex/hello.apex
```

## Architecture Overview

### Core Components Structure
The application follows Salesforce metadata structure with FDL_ prefix for all custom components:

- **Custom Object:** `FDL_Flow_Debug_Log__c` - Stores flow execution debug data with JSON variable storage
- **Apex Classes:** 
  - `FDL_FlowDebugController` - Main invocable controller for Flow integration
  - `FDL_FlowDebugService` - Service layer for data processing and session management
  - `FDL_FlowDebugDataExport` - Export functionality
- **LWC Components:**
  - `fdlDebugConsole` - Main debug interface with real-time monitoring
  - `fdlDebugTimeline` - Visual timeline of flow execution stages
  - `fdlVariableViewer` - JSON variable inspection and comparison
- **Permission Set:** `FDL_Flow_Debug_User` - Controls access to FDL functionality

### Data Model
The central object `FDL_Flow_Debug_Log__c` captures:
- Flow execution metadata (name, version, stage, status)
- Variable states as JSON in `Variables_JSON__c` field
- Session tracking via `Session_ID__c` for grouping related logs
- Performance metrics with `Execution_Time_ms__c`
- Error details and user context
- Parent-child relationships for subflow tracking

### Integration Pattern
Flows integrate via @InvocableMethod in `FDL_FlowDebugController.logFlowExecution()`. Admins add debug actions at key flow stages to capture variable states and execution paths.

## Development Guidelines

### Naming Conventions
- All custom metadata prefixed with `FDL_` 
- Apex: PascalCase for classes, camelCase for variables
- LWC: camelCase for component names and properties

### Security Requirements
- All Apex classes use `with sharing`
- CRUD/FLS checks required in all data access
- Input validation on all user inputs
- No hardcoded IDs or sensitive data

### Performance Considerations
- Bulkified Apex code for handling 200+ records
- Efficient SOQL (no queries in loops, max 100 per transaction)
- Asynchronous processing for large operations
- JSON field size management for large variable payloads

### Testing Standards
- Minimum 85% code coverage for all Apex classes
- Test both positive and negative scenarios
- Bulk operation testing (200+ records)
- User permission testing
- Mock external dependencies

## Project Status

The codebase is currently in planning phase with comprehensive documentation in PROJECT_CONTEXT.md. Implementation should follow the phase-by-phase approach:
1. Data Model Setup (Custom Object)
2. Apex Development (Controller, Service, Tests)
3. Lightning Web Components
4. Permission Sets and Security
5. Lightning App & Tab
6. Flow Integration Setup
7. Reports and Dashboards
8. Documentation

Reference PROJECT_CONTEXT.md for detailed implementation steps and requirements for each phase.