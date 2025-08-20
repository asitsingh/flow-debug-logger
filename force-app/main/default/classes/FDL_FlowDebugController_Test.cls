@IsTest
private class FDL_FlowDebugController_Test {
    
    @TestSetup
    static void setupTestData() {
        List<FDL_Flow_Debug_Log__c> testLogs = new List<FDL_Flow_Debug_Log__c>();
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Test_Flow_1',
            Flow_Version__c = '1.0',
            Stage__c = 'Start',
            Status__c = 'Success',
            Variables_JSON__c = '{"testVar": "testValue"}',
            Session_ID__c = 'TEST_SESSION_1',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Log_Level__c = 'INFO',
            Element_Type__c = 'Start'
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Test_Flow_1',
            Flow_Version__c = '1.0',
            Stage__c = 'Decision',
            Status__c = 'Error',
            Variables_JSON__c = '{"errorVar": "errorValue"}',
            Session_ID__c = 'TEST_SESSION_1',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Error_Message__c = 'Test error message',
            Log_Level__c = 'ERROR',
            Element_Type__c = 'Decision'
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Test_Flow_2',
            Flow_Version__c = '2.0',
            Stage__c = 'Assignment',
            Status__c = 'Warning',
            Variables_JSON__c = '{"warningVar": "warningValue"}',
            Session_ID__c = 'TEST_SESSION_2',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now().addDays(-2),
            Log_Level__c = 'WARN',
            Element_Type__c = 'Assignment'
        ));
        
        insert testLogs;
    }
    
    @IsTest
    static void testLogFlowExecution_Success() {
        Test.startTest();
        
        List<FDL_FlowDebugController.FlowDebugRequest> requests = new List<FDL_FlowDebugController.FlowDebugRequest>();
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = 'Test_Invocable_Flow';
        request.flowVersion = '1.0';
        request.stage = 'Test Stage';
        request.status = 'Success';
        request.variablesJSON = '{"testVariable": "testValue"}';
        request.sessionId = 'TEST_INVOCABLE_SESSION';
        request.logLevel = 'INFO';
        request.elementType = 'Action';
        
        requests.add(request);
        
        List<FDL_FlowDebugController.FlowDebugResponse> responses = FDL_FlowDebugController.logFlowExecution(requests);
        
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Should return one response');
        System.assertEquals(true, responses[0].success, 'Response should indicate success');
        System.assertNotEquals(null, responses[0].debugLogId, 'Should return debug log ID');
        
        List<FDL_Flow_Debug_Log__c> insertedLogs = [
            SELECT Id, Flow_Name__c, Stage__c, Status__c, Variables_JSON__c, Session_ID__c
            FROM FDL_Flow_Debug_Log__c
            WHERE Flow_Name__c = 'Test_Invocable_Flow'
        ];
        
        System.assertEquals(1, insertedLogs.size(), 'Should insert one debug log');
        System.assertEquals('Test_Invocable_Flow', insertedLogs[0].Flow_Name__c);
        System.assertEquals('Test Stage', insertedLogs[0].Stage__c);
        System.assertEquals('Success', insertedLogs[0].Status__c);
    }
    
    @IsTest
    static void testLogFlowExecution_MultipleRequests() {
        Test.startTest();
        
        List<FDL_FlowDebugController.FlowDebugRequest> requests = new List<FDL_FlowDebugController.FlowDebugRequest>();
        
        for (Integer i = 0; i < 3; i++) {
            FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
            request.flowName = 'Bulk_Test_Flow_' + i;
            request.stage = 'Stage_' + i;
            request.status = 'Success';
            request.sessionId = 'BULK_SESSION';
            request.logLevel = 'INFO';
            
            requests.add(request);
        }
        
        List<FDL_FlowDebugController.FlowDebugResponse> responses = FDL_FlowDebugController.logFlowExecution(requests);
        
        Test.stopTest();
        
        System.assertEquals(3, responses.size(), 'Should return three responses');
        
        for (FDL_FlowDebugController.FlowDebugResponse response : responses) {
            System.assertEquals(true, response.success, 'All responses should indicate success');
            System.assertNotEquals(null, response.debugLogId, 'All responses should have debug log IDs');
        }
        
        List<FDL_Flow_Debug_Log__c> insertedLogs = [
            SELECT Id FROM FDL_Flow_Debug_Log__c WHERE Session_ID__c = 'BULK_SESSION'
        ];
        
        System.assertEquals(3, insertedLogs.size(), 'Should insert three debug logs');
    }
    
    @IsTest
    static void testLogFlowExecution_EmptyRequests() {
        Test.startTest();
        
        List<FDL_FlowDebugController.FlowDebugResponse> responses = FDL_FlowDebugController.logFlowExecution(new List<FDL_FlowDebugController.FlowDebugRequest>());
        
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Should return one error response');
        System.assertEquals(false, responses[0].success, 'Response should indicate failure');
        System.assertEquals('No debug requests provided', responses[0].errorMessage);
    }
    
    @IsTest
    static void testLogFlowExecution_NullRequests() {
        Test.startTest();
        
        List<FDL_FlowDebugController.FlowDebugResponse> responses = FDL_FlowDebugController.logFlowExecution(null);
        
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Should return one error response');
        System.assertEquals(false, responses[0].success, 'Response should indicate failure');
        System.assertEquals('No debug requests provided', responses[0].errorMessage);
    }
    
    @IsTest
    static void testGetFlowDebugLogs() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugController.getFlowDebugLogs('Test_Flow_1', null, 10);
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return two logs for Test_Flow_1');
        System.assertEquals('Test_Flow_1', logs[0].Flow_Name__c);
    }
    
    @IsTest
    static void testGetFlowDebugLogs_BySession() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugController.getFlowDebugLogs(null, 'TEST_SESSION_1', 10);
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return two logs for TEST_SESSION_1');
        System.assertEquals('TEST_SESSION_1', logs[0].Session_ID__c);
    }
    
    @IsTest
    static void testGetRecentErrorLogs() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> errorLogs = FDL_FlowDebugController.getRecentErrorLogs(10);
        
        Test.stopTest();
        
        System.assertEquals(1, errorLogs.size(), 'Should return one error log');
        System.assertEquals('Error', errorLogs[0].Status__c);
        System.assertEquals('Test error message', errorLogs[0].Error_Message__c);
    }
    
    @IsTest
    static void testExportDebugLogs() {
        Test.startTest();
        
        String csvData = FDL_FlowDebugController.exportDebugLogs('Test_Flow_1', null, Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvData, 'Should return CSV data');
        System.assert(csvData.contains('Test_Flow_1'), 'CSV should contain flow name');
        System.assert(csvData.contains('Record Name'), 'CSV should contain header');
    }
    
    @IsTest
    static void testClearOldLogs() {
        FDL_Flow_Debug_Log__c oldLog = new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Old_Test_Flow',
            Status__c = 'Success',
            Session_ID__c = 'OLD_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now().addDays(-5),
            Log_Level__c = 'INFO'
        );
        insert oldLog;
        
        Test.startTest();
        
        Boolean result = FDL_FlowDebugController.clearOldLogs(1);
        
        Test.stopTest();
        
        System.assertEquals(true, result, 'Should successfully clear old logs');
        
        List<FDL_Flow_Debug_Log__c> remainingLogs = [
            SELECT Id FROM FDL_Flow_Debug_Log__c WHERE Id = :oldLog.Id
        ];
        
        System.assertEquals(0, remainingLogs.size(), 'Old logs should be deleted');
    }
    
    @IsTest
    static void testAuraExceptionHandling() {
        Test.startTest();
        
        try {
            FDL_FlowDebugController.getFlowDebugLogs('NonExistentFlow', 'NonExistentSession', -1);
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error retrieving debug logs'), 'Should throw AuraHandledException');
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testInvalidFlowNameHandling() {
        Test.startTest();
        
        List<FDL_FlowDebugController.FlowDebugRequest> requests = new List<FDL_FlowDebugController.FlowDebugRequest>();
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = null;
        request.stage = 'Test Stage';
        
        requests.add(request);
        
        List<FDL_FlowDebugController.FlowDebugResponse> responses = FDL_FlowDebugController.logFlowExecution(requests);
        
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Should return one response');
        System.assertEquals(false, responses[0].success, 'Response should indicate failure');
        System.assert(responses[0].errorMessage.contains('Error logging flow execution'), 'Should contain error message');
    }
}