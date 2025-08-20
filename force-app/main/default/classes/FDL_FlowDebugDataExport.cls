public with sharing class FDL_FlowDebugDataExport {
    
    public static String exportToCSV(String flowName, String sessionId, Date startDate, Date endDate) {
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getLogsByDateRange(startDate, endDate, flowName, sessionId);
        
        if (logs.isEmpty()) {
            return 'No debug logs found for the specified criteria.';
        }
        
        return generateCSVContent(logs);
    }
    
    public static String exportErrorLogsToCSV(Integer limitRecords) {
        List<FDL_Flow_Debug_Log__c> errorLogs = FDL_FlowDebugService.getRecentErrorLogs(limitRecords);
        
        if (errorLogs.isEmpty()) {
            return 'No error logs found.';
        }
        
        return generateCSVContent(errorLogs);
    }
    
    public static String exportSessionLogsToCSV(String sessionId) {
        List<FDL_Flow_Debug_Log__c> sessionLogs = FDL_FlowDebugService.getDebugLogs(null, sessionId, null);
        
        if (sessionLogs.isEmpty()) {
            return 'No logs found for session: ' + sessionId;
        }
        
        return generateCSVContent(sessionLogs);
    }
    
    public static String generateDebugReport(String flowName, String sessionId, Date startDate, Date endDate) {
        List<FDL_Flow_Debug_Log__c> logs = FDL_FlowDebugService.getLogsByDateRange(startDate, endDate, flowName, sessionId);
        
        if (logs.isEmpty()) {
            return 'No debug logs found for the specified criteria.';
        }
        
        Map<String, Object> stats = FDL_FlowDebugService.getDebugStatistics();
        
        String report = 'FLOW DEBUG REPORT\n';
        report += '==================\n\n';
        
        if (String.isNotBlank(flowName)) {
            report += 'Flow Name: ' + flowName + '\n';
        }
        
        if (String.isNotBlank(sessionId)) {
            report += 'Session ID: ' + sessionId + '\n';
        }
        
        if (startDate != null) {
            report += 'Start Date: ' + startDate.format() + '\n';
        }
        
        if (endDate != null) {
            report += 'End Date: ' + endDate.format() + '\n';
        }
        
        report += 'Generated: ' + System.now().format() + '\n';
        report += 'Total Records: ' + logs.size() + '\n\n';
        
        report += generateExecutionSummary(logs);
        report += '\n\nDETAILED LOG ENTRIES\n';
        report += '====================\n\n';
        
        for (FDL_Flow_Debug_Log__c log : logs) {
            report += formatLogEntry(log) + '\n';
        }
        
        return report;
    }
    
    private static String generateCSVContent(List<FDL_Flow_Debug_Log__c> logs) {
        String csvHeader = 'Record Name,Flow Name,Flow Version,Stage,Status,Log Level,Element Type,' +
                          'Timestamp,User ID,Session ID,Record ID,Execution Time (ms),Error Message,Variables JSON\n';
        
        String csvContent = csvHeader;
        
        for (FDL_Flow_Debug_Log__c log : logs) {
            List<String> fields = new List<String>();
            
            fields.add(escapeCSVField(log.Name));
            fields.add(escapeCSVField(log.Flow_Name__c));
            fields.add(escapeCSVField(log.Flow_Version__c));
            fields.add(escapeCSVField(log.Stage__c));
            fields.add(escapeCSVField(log.Status__c));
            fields.add(escapeCSVField(log.Log_Level__c));
            fields.add(escapeCSVField(log.Element_Type__c));
            fields.add(escapeCSVField(log.Timestamp__c != null ? log.Timestamp__c.format() : ''));
            fields.add(escapeCSVField(log.User__c));
            fields.add(escapeCSVField(log.Session_ID__c));
            fields.add(escapeCSVField(log.Record_ID__c));
            fields.add(escapeCSVField(log.Execution_Time_ms__c != null ? String.valueOf(log.Execution_Time_ms__c) : ''));
            fields.add(escapeCSVField(log.Error_Message__c));
            fields.add(escapeCSVField(truncateForCSV(log.Variables_JSON__c)));
            
            csvContent += String.join(fields, ',') + '\n';
        }
        
        return csvContent;
    }
    
    private static String generateExecutionSummary(List<FDL_Flow_Debug_Log__c> logs) {
        Map<String, Integer> statusCounts = new Map<String, Integer>();
        Map<String, Integer> logLevelCounts = new Map<String, Integer>();
        Set<String> uniqueFlows = new Set<String>();
        Set<String> uniqueSessions = new Set<String>();
        Integer errorCount = 0;
        
        for (FDL_Flow_Debug_Log__c log : logs) {
            if (String.isNotBlank(log.Status__c)) {
                statusCounts.put(log.Status__c, statusCounts.containsKey(log.Status__c) ? statusCounts.get(log.Status__c) + 1 : 1);
            }
            
            if (String.isNotBlank(log.Log_Level__c)) {
                logLevelCounts.put(log.Log_Level__c, logLevelCounts.containsKey(log.Log_Level__c) ? logLevelCounts.get(log.Log_Level__c) + 1 : 1);
            }
            
            if (String.isNotBlank(log.Flow_Name__c)) {
                uniqueFlows.add(log.Flow_Name__c);
            }
            
            if (String.isNotBlank(log.Session_ID__c)) {
                uniqueSessions.add(log.Session_ID__c);
            }
            
            if (log.Status__c == 'Error' || log.Log_Level__c == 'ERROR') {
                errorCount++;
            }
        }
        
        String summary = 'EXECUTION SUMMARY\n';
        summary += '-----------------\n';
        summary += 'Total Log Entries: ' + logs.size() + '\n';
        summary += 'Unique Flows: ' + uniqueFlows.size() + '\n';
        summary += 'Unique Sessions: ' + uniqueSessions.size() + '\n';
        summary += 'Error Entries: ' + errorCount + '\n\n';
        
        summary += 'Status Breakdown:\n';
        for (String status : statusCounts.keySet()) {
            summary += '  ' + status + ': ' + statusCounts.get(status) + '\n';
        }
        
        summary += '\nLog Level Breakdown:\n';
        for (String logLevel : logLevelCounts.keySet()) {
            summary += '  ' + logLevel + ': ' + logLevelCounts.get(logLevel) + '\n';
        }
        
        return summary;
    }
    
    private static String formatLogEntry(FDL_Flow_Debug_Log__c log) {
        String entry = '[' + (log.Timestamp__c != null ? log.Timestamp__c.format() : 'Unknown Time') + '] ';
        entry += log.Flow_Name__c + ' - ' + (log.Stage__c != null ? log.Stage__c : 'Unknown Stage');
        entry += ' (' + (log.Status__c != null ? log.Status__c : 'Unknown Status') + ')';
        
        if (String.isNotBlank(log.Error_Message__c)) {
            entry += '\n  Error: ' + log.Error_Message__c;
        }
        
        if (String.isNotBlank(log.Variables_JSON__c)) {
            entry += '\n  Variables: ' + truncateForReport(log.Variables_JSON__c);
        }
        
        entry += '\n  Session: ' + (log.Session_ID__c != null ? log.Session_ID__c : 'Unknown');
        entry += '\n  User: ' + (log.User__c != null ? log.User__c : 'Unknown');
        
        return entry;
    }
    
    private static String escapeCSVField(String field) {
        if (String.isBlank(field)) {
            return '';
        }
        
        String escaped = field.replace('"', '""');
        
        if (escaped.contains(',') || escaped.contains('\n') || escaped.contains('"')) {
            escaped = '"' + escaped + '"';
        }
        
        return escaped;
    }
    
    private static String truncateForCSV(String text) {
        if (String.isBlank(text)) {
            return '';
        }
        
        return text.length() > 1000 ? text.substring(0, 997) + '...' : text;
    }
    
    private static String truncateForReport(String text) {
        if (String.isBlank(text)) {
            return '';
        }
        
        return text.length() > 500 ? text.substring(0, 497) + '...' : text;
    }
}