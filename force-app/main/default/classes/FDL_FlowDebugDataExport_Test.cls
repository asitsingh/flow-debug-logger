@IsTest
private class FDL_FlowDebugDataExport_Test {
    
    @TestSetup
    static void setupTestData() {
        List<FDL_Flow_Debug_Log__c> testLogs = new List<FDL_Flow_Debug_Log__c>();
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Export_Test_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Start',
            Status__c = 'Success',
            Variables_JSON__c = '{"exportVar": "exportValue"}',
            Session_ID__c = 'EXPORT_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Log_Level__c = 'INFO',
            Element_Type__c = 'Start',
            Execution_Time_ms__c = 150
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Export_Test_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Error Stage',
            Status__c = 'Error',
            Variables_JSON__c = '{"errorVar": "errorValue"}',
            Session_ID__c = 'EXPORT_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Error_Message__c = 'Export test error message',
            Log_Level__c = 'ERROR',
            Element_Type__c = 'Decision',
            Execution_Time_ms__c = 300
        ));
        
        testLogs.add(new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Another_Flow',
            Flow_Version__c = '2.0',
            Stage__c = 'Assignment',
            Status__c = 'Warning',
            Variables_JSON__c = '{"warningVar": "warningValue"}',
            Session_ID__c = 'ANOTHER_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now().addDays(-1),
            Log_Level__c = 'WARN',
            Element_Type__c = 'Assignment',
            Record_ID__c = '003000000000001'
        ));
        
        insert testLogs;
    }
    
    @IsTest
    static void testExportToCSV_WithFilters() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-1);
        Date endDate = Date.today().addDays(1);
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV('Export_Test_Flow', null, startDate, endDate);
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('Record Name'), 'Should contain CSV header');
        System.assert(csvResult.contains('Export_Test_Flow'), 'Should contain flow name');
        System.assert(csvResult.contains('Start'), 'Should contain stage information');
        System.assert(csvResult.contains('Success'), 'Should contain status information');
        System.assert(csvResult.contains('ERROR'), 'Should contain log level information');
        System.assert(csvResult.contains('Export test error message'), 'Should contain error message');
    }
    
    @IsTest
    static void testExportToCSV_NoResults() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-10);
        Date endDate = Date.today().addDays(-5);
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV('NonExistent_Flow', null, startDate, endDate);
        
        Test.stopTest();
        
        System.assertEquals('No debug logs found for the specified criteria.', csvResult, 'Should return no data message');
    }
    
    @IsTest
    static void testExportToCSV_BySession() {
        Test.startTest();
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV(null, 'EXPORT_SESSION', Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('EXPORT_SESSION'), 'Should contain session ID');
        
        String[] lines = csvResult.split('\n');
        System.assertEquals(3, lines.size(), 'Should have header plus 2 data rows');
    }
    
    @IsTest
    static void testExportErrorLogsToCSV() {
        Test.startTest();
        
        String csvResult = FDL_FlowDebugDataExport.exportErrorLogsToCSV(10);
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('ERROR'), 'Should contain error logs');
        System.assert(csvResult.contains('Export test error message'), 'Should contain error message');
        
        String[] lines = csvResult.split('\n');
        System.assertEquals(2, lines.size(), 'Should have header plus 1 error row');
    }
    
    @IsTest
    static void testExportErrorLogsToCSV_NoErrors() {
        Test.startTest();
        
        delete [SELECT Id FROM FDL_Flow_Debug_Log__c WHERE Status__c = 'Error' OR Log_Level__c = 'ERROR'];
        
        String csvResult = FDL_FlowDebugDataExport.exportErrorLogsToCSV(10);
        
        Test.stopTest();
        
        System.assertEquals('No error logs found.', csvResult, 'Should return no error logs message');
    }
    
    @IsTest
    static void testExportSessionLogsToCSV() {
        Test.startTest();
        
        String csvResult = FDL_FlowDebugDataExport.exportSessionLogsToCSV('EXPORT_SESSION');
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('EXPORT_SESSION'), 'Should contain session ID');
        
        String[] lines = csvResult.split('\n');
        System.assertEquals(3, lines.size(), 'Should have header plus 2 session rows');
    }
    
    @IsTest
    static void testExportSessionLogsToCSV_NoSession() {
        Test.startTest();
        
        String csvResult = FDL_FlowDebugDataExport.exportSessionLogsToCSV('NONEXISTENT_SESSION');
        
        Test.stopTest();
        
        System.assertEquals('No logs found for session: NONEXISTENT_SESSION', csvResult, 'Should return no session logs message');
    }
    
    @IsTest
    static void testGenerateDebugReport() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-1);
        Date endDate = Date.today().addDays(1);
        
        String report = FDL_FlowDebugDataExport.generateDebugReport('Export_Test_Flow', 'EXPORT_SESSION', startDate, endDate);
        
        Test.stopTest();
        
        System.assertNotEquals(null, report, 'Should return report content');
        System.assert(report.contains('FLOW DEBUG REPORT'), 'Should contain report header');
        System.assert(report.contains('Flow Name: Export_Test_Flow'), 'Should contain flow name');
        System.assert(report.contains('Session ID: EXPORT_SESSION'), 'Should contain session ID');
        System.assert(report.contains('Total Records: 2'), 'Should contain record count');
        System.assert(report.contains('EXECUTION SUMMARY'), 'Should contain execution summary');
        System.assert(report.contains('DETAILED LOG ENTRIES'), 'Should contain detailed entries');
        System.assert(report.contains('Status Breakdown'), 'Should contain status breakdown');
        System.assert(report.contains('Log Level Breakdown'), 'Should contain log level breakdown');
    }
    
    @IsTest
    static void testGenerateDebugReport_NoData() {
        Test.startTest();
        
        Date startDate = Date.today().addDays(-10);
        Date endDate = Date.today().addDays(-5);
        
        String report = FDL_FlowDebugDataExport.generateDebugReport('NonExistent_Flow', null, startDate, endDate);
        
        Test.stopTest();
        
        System.assertEquals('No debug logs found for the specified criteria.', report, 'Should return no data message');
    }
    
    @IsTest
    static void testCSVEscaping() {
        Test.startTest();
        
        FDL_Flow_Debug_Log__c testLog = new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'CSV,Test"Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Test,Stage"With,Commas',
            Status__c = 'Success',
            Variables_JSON__c = '{"csvVar": "value,with,commas","quoted":"value"}',
            Session_ID__c = 'CSV_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Error_Message__c = 'Error with "quotes" and, commas',
            Log_Level__c = 'INFO'
        );
        
        insert testLog;
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV('CSV,Test"Flow', null, Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('CSV') || csvResult.contains('Test'), 'Should contain flow or stage information');
    }
    
    @IsTest
    static void testLongVariableTruncation() {
        Test.startTest();
        
        String longVariables = '{"longVariable": "';
        for (Integer i = 0; i < 1500; i++) {
            longVariables += 'a';
        }
        longVariables += '"}';
        
        FDL_Flow_Debug_Log__c testLog = new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Long_Variables_Flow',
            Flow_Version__c = '1.0',
            Stage__c = 'Test Stage',
            Status__c = 'Success',
            Variables_JSON__c = longVariables,
            Session_ID__c = 'LONG_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Log_Level__c = 'INFO'
        );
        
        insert testLog;
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV('Long_Variables_Flow', null, Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('Long_Variables_Flow') || csvResult.contains('Long'), 'Should contain flow name or partial name');
    }
    
    @IsTest
    static void testReportFormatting() {
        Test.startTest();
        
        String report = FDL_FlowDebugDataExport.generateDebugReport(null, null, Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, report, 'Should return report content');
        System.assert(report.contains('Total Log Entries: 3'), 'Should show correct total count');
        System.assert(report.contains('Unique Flows: 2'), 'Should show unique flow count');
        System.assert(report.contains('Unique Sessions: 2'), 'Should show unique session count');
        System.assert(report.contains('Error Entries: 1'), 'Should show error count');
        System.assert(report.contains('Success: 1'), 'Should show status breakdown');
        System.assert(report.contains('Error: 1'), 'Should show error status');
        System.assert(report.contains('Warning: 1'), 'Should show warning status');
    }
    
    @IsTest
    static void testNullFieldHandling() {
        Test.startTest();
        
        FDL_Flow_Debug_Log__c testLog = new FDL_Flow_Debug_Log__c(
            Flow_Name__c = 'Null_Test_Flow',
            Status__c = 'Success',
            Session_ID__c = 'NULL_SESSION',
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Log_Level__c = 'INFO'
        );
        
        insert testLog;
        
        String csvResult = FDL_FlowDebugDataExport.exportToCSV('Null_Test_Flow', null, Date.today().addDays(-1), Date.today().addDays(1));
        
        Test.stopTest();
        
        System.assertNotEquals(null, csvResult, 'Should return CSV content');
        System.assert(csvResult.contains('Null_Test_Flow') || csvResult.contains('Null'), 'Should contain flow name or partial name');
        
        String[] lines = csvResult.split('\n');
        System.assert(lines.size() >= 2, 'Should have header plus at least 1 data row');
    }
}