@IsTest
private class FDL_FlowDebugService_Test {
    
    @TestSetup
    static void setupTestData() {
        List<FDL_Flow_Debug_Log__c> testLogs = new List<FDL_Flow_Debug_Log__c>();
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Service_Test_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Start',
            Status__c = 'Success',
            Variables_JSON__c = '{"serviceVar": "serviceValue"}',
            Session_ID__c = 'SERVICE_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Log_Level__c = 'INFO',
            Element_Type__c = 'Start'
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Service_Test_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Error Stage',
            Status__c = 'Error',
            Variables_JSON__c = '{"errorVar": "errorValue"}',
            Session_ID__c = 'SERVICE_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Error_Message__c = 'Service test error',
            Log_Level__c = 'ERROR',
            Element_Type__c = 'Decision'
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Old_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Old Stage',
            Status__c = 'Success',
            Session_ID__c = 'OLD_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now().addDays(-35),
            Log_Level__c = 'INFO'
        ));
        
        insert testLogs;
    }
    
    @IsTest
    static void testCreateDebugLog_Success() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = 'Unit_Test_Flow';
        request.flowVersion = '2.0';
        request.stage = 'Unit Test Stage';
        request.status = 'Success';
        request.variablesJSON = '{"unitTestVar": "unitTestValue"}';
        request.sessionId = 'UNIT_TEST_SESSION';
        request.errorMessage = null;
        request.recordId = '003000000000001';
        request.logLevel = 'DEBUG';
        request.elementType = 'Action';
        
        FDL_Flow_Debug_Log__c result = FDL_FlowDebugService.createDebugLog(request);
        
        Test.stopTest();
        
        System.assertEquals('Unit_Test_Flow', result.Flow_Name__c);
        System.assertEquals('2.0', result.Flow_Version__c);
        System.assertEquals('Unit Test Stage', result.Stage__c);
        System.assertEquals('Success', result.Status__c);
        System.assertEquals('{"unitTestVar": "unitTestValue"}', result.Variables_JSON__c);
        System.assertEquals('UNIT_TEST_SESSION', result.Session_ID__c);
        System.assertEquals(UserInfo.getUserId(), result.User__c);
        System.assertEquals('003000000000001', result.Record_ID__c);
        System.assertEquals('DEBUG', result.Log_Level__c);
        System.assertEquals('Action', result.Element_Type__c);
        System.assertNotEquals(null, result.Timestamp__c);
    }
    
    @IsTest
    static void testCreateDebugLog_WithDefaults() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = 'Minimal_Flow';
        
        FDL_Flow_Debug_Log__c result = FDL_FlowDebugService.createDebugLog(request);
        
        Test.stopTest();
        
        System.assertEquals('Minimal_Flow', result.Flow_Name__c);
        System.assertEquals('Info', result.Status__c);
        System.assertEquals('INFO', result.Log_Level__c);
        System.assertNotEquals(null, result.Session_ID__c);
        System.assert(result.Session_ID__c.startsWith('FDL_'), 'Should generate session ID with FDL prefix');
    }
    
    @IsTest
    static void testCreateDebugLog_InvalidFlowName() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = '';
        
        try {
            FDL_FlowDebugService.createDebugLog(request);
            System.assert(false, 'Should throw exception for empty flow name');
        } catch (IllegalArgumentException e) {
            System.assertEquals('Flow name is required for debug logging', e.getMessage());
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testCreateDebugLog_NullRequest() {
        Test.startTest();
        
        try {
            FDL_FlowDebugService.createDebugLog(null);
            System.assert(false, 'Should throw exception for null request');
        } catch (IllegalArgumentException e) {
            System.assertEquals('Flow name is required for debug logging', e.getMessage());
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testGetDebugLogs_ByFlowName() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getDebugLogs('Service_Test_Flow', null, 10);
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return two logs for Service_Test_Flow');
        System.assertEquals('Service_Test_Flow', logs[0].Flow_Name__c);
    }
    
    @IsTest
    static void testGetDebugLogs_BySessionId() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getDebugLogs(null, 'SERVICE_SESSION', 10);
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return two logs for SERVICE_SESSION');
        System.assertEquals('SERVICE_SESSION', logs[0].Session_ID__c);
    }
    
    @IsTest
    static void testGetDebugLogs_WithLimit() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getDebugLogs(null, null, 2);
        
        Test.stopTest();
        
        System.assert(logs.size() <= 2, 'Should respect the limit parameter');
    }
    
    @IsTest
    static void testGetRecentErrorLogs() {
        Test.startTest();
        
        List<FDL_Flow_Debug_Log__c> errorLogs = FDL_FlowDebugService.getRecentErrorLogs(10);
        
        Test.stopTest();
        
        System.assertEquals(1, errorLogs.size(), 'Should return one error log');
        System.assertEquals('Error', errorLogs[0].Status__c);
        System.assertEquals('ERROR', errorLogs[0].Log_Level__c);
    }
    
    @IsTest
    static void testGetLogsByDateRange() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-1);
        Date endDate = Date.today().addDays(1);
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getLogsByDateRange(startDate, endDate, null, null);
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return logs within date range');
        
        for (FDL_Flow_Debug_Log__c log : logs) {
            Date logDate = log.Timestamp__c.date();
            System.assert(logDate >= startDate && logDate <= endDate, 'Log should be within date range');
        }
    }
    
    @IsTest
    static void testGetLogsByDateRange_WithFilters() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-1);
        Date endDate = Date.today().addDays(1);
        
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getLogsByDateRange(startDate, endDate, 'Service_Test_Flow', 'SERVICE_SESSION');
        
        Test.stopTest();
        
        System.assertEquals(2, logs.size(), 'Should return filtered logs within date range');
        System.assertEquals('Service_Test_Flow', logs[0].Flow_Name__c);
        System.assertEquals('SERVICE_SESSION', logs[0].Session_ID__c);
    }
    
    @IsTest
    static void testClearOldLogs() {
        Test.startTest();
        
        Boolean result = FDL_FlowDebugService.clearOldLogs(30);
        
        Test.stopTest();
        
        System.assertEquals(true, result, 'Should successfully clear old logs');
        
        List<FDL_Flow_Debug_Log__c> remainingLogs = [
            SELECT Id FROM FDL_Flow_Debug_Log__c WHERE Flow_Name__c = 'Old_Flow'
        ];
        
        System.assertEquals(0, remainingLogs.size(), 'Old logs should be deleted');
    }
    
    @IsTest
    static void testClearOldLogs_NoOldLogs() {
        Test.startTest();
        
        Boolean result = FDL_FlowDebugService.clearOldLogs(50);
        
        Test.stopTest();
        
        System.assertEquals(false, result, 'Should return false when no old logs to clear');
    }
    
    @IsTest
    static void testGetDebugStatistics() {
        Test.startTest();
        
        Map<String, Object> stats = FDL_FlowDebugService.getDebugStatistics();
        
        Test.stopTest();
        
        System.assertNotEquals(null, stats, 'Should return statistics map');
        System.assert(stats.containsKey('totalLogsToday'), 'Should contain total logs today');
        System.assert(stats.containsKey('uniqueFlowsToday'), 'Should contain unique flows today');
        System.assert(stats.containsKey('uniqueSessionsToday'), 'Should contain unique sessions today');
        System.assert(stats.containsKey('errorLogsToday'), 'Should contain error logs today');
    }
    
    @IsTest
    static void testValidateAndSetStatus() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request1 = new FDL_FlowDebugController.FlowDebugRequest();
        request1.flowName = 'Status_Test_Flow';
        request1.status = 'success';
        
        FDL_Flow_Debug_Log__c result1 = FDL_FlowDebugService.createDebugLog(request1);
        System.assertEquals('Success', result1.Status__c, 'Should normalize status to Success');
        
        FDL_FlowDebugController.FlowDebugRequest request2 = new FDL_FlowDebugController.FlowDebugRequest();
        request2.flowName = 'Status_Test_Flow';
        request2.status = 'InvalidStatus';
        
        FDL_Flow_Debug_Log__c result2 = FDL_FlowDebugService.createDebugLog(request2);
        System.assertEquals('Info', result2.Status__c, 'Should default invalid status to Info');
        
        Test.stopTest();
    }
    
    @IsTest
    static void testValidateAndSetLogLevel() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request1 = new FDL_FlowDebugController.FlowDebugRequest();
        request1.flowName = 'LogLevel_Test_Flow';
        request1.logLevel = 'debug';
        
        FDL_Flow_Debug_Log__c result1 = FDL_FlowDebugService.createDebugLog(request1);
        System.assertEquals('DEBUG', result1.Log_Level__c, 'Should normalize log level to DEBUG');
        
        FDL_FlowDebugController.FlowDebugRequest request2 = new FDL_FlowDebugController.FlowDebugRequest();
        request2.flowName = 'LogLevel_Test_Flow';
        request2.logLevel = 'InvalidLevel';
        
        FDL_Flow_Debug_Log__c result2 = FDL_FlowDebugService.createDebugLog(request2);
        System.assertEquals('INFO', result2.Log_Level__c, 'Should default invalid log level to INFO');
        
        Test.stopTest();
    }
    
    @IsTest
    static void testSanitizeVariablesJSON() {
        Test.startTest();
        
        FDL_FlowDebugController.FlowDebugRequest request1 = new FDL_FlowDebugController.FlowDebugRequest();
        request1.flowName = 'JSON_Test_Flow';
        request1.variablesJSON = '{"validJSON": "value"}';
        
        FDL_Flow_Debug_Log__c result1 = FDL_FlowDebugService.createDebugLog(request1);
        System.assertEquals('{"validJSON": "value"}', result1.Variables_JSON__c, 'Should preserve valid JSON');
        
        FDL_FlowDebugController.FlowDebugRequest request2 = new FDL_FlowDebugController.FlowDebugRequest();
        request2.flowName = 'JSON_Test_Flow';
        request2.variablesJSON = 'Invalid JSON string';
        
        FDL_Flow_Debug_Log__c result2 = FDL_FlowDebugService.createDebugLog(request2);
        System.assert(result2.Variables_JSON__c.contains('"error": "Invalid JSON provided"'), 'Should handle invalid JSON');
        
        Test.stopTest();
    }
    
    @IsTest
    static void testLongVariablesJSON() {
        Test.startTest();
        
        String longJSON = '{"longVariable": "';
        for (Integer i = 0; i < 131070; i++) {
            longJSON += 'a';
        }
        longJSON += '"}';
        
        FDL_FlowDebugController.FlowDebugRequest request = new FDL_FlowDebugController.FlowDebugRequest();
        request.flowName = 'Long_JSON_Flow';
        request.variablesJSON = longJSON;
        
        FDL_Flow_Debug_Log__c result = FDL_FlowDebugService.createDebugLog(request);
        
        Test.stopTest();
        
        System.assert(result.Variables_JSON__c.length() <= 131072, 'Should truncate long JSON');
        if (result.Variables_JSON__c.length() == 131072) {
            System.assert(result.Variables_JSON__c.endsWith('...'), 'Should end with truncation indicator');
        }
    }
}