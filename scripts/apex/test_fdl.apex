// Test the FDL @InvocableMethod directly
FDL_FlowDebugController.FlowDebugRequest req = new FDL_FlowDebugController.FlowDebugRequest();
req.flowName = 'FDL Test Flow';
req.stage = 'Step 1';
req.status = 'Success';
req.variablesJSON = '{"testVar": "testValue", "stepNumber": 1}';
req.sessionId = 'TEST-SESSION-001';

List<FDL_FlowDebugController.FlowDebugRequest> requests = new List<FDL_FlowDebugController.FlowDebugRequest>();
requests.add(req);

try {
    FDL_FlowDebugController.logFlowExecution(requests);
    System.debug('SUCCESS: FDL @InvocableMethod executed successfully');
} catch (Exception e) {
    System.debug('ERROR: ' + e.getTypeName() + ': ' + e.getMessage());
    System.debug('STACK TRACE: ' + e.getStackTraceString());
}