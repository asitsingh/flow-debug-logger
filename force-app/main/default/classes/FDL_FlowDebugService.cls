public with sharing class FDL_FlowDebugService {
    
    private static final Integer DEFAULT_LIMIT = 100;
    private static final Integer DEFAULT_DAYS_TO_KEEP = 30;
    
    public static FDL_Flow_Debug_Log__c createDebugLog(FDL_FlowDebugController.FlowDebugRequest request) {
        if (request == null || String.isBlank(request.flowName)) {
            throw new IllegalArgumentException('Flow name is required for debug logging');
        }
        
        FDL_Flow_Debug_Log__c debugLog = new FDL_Flow_Debug_Log__c();
        
        debugLog.Flow_Name__c = request.flowName;
        debugLog.Flow_Version__c = request.flowVersion;
        debugLog.Stage__c = request.stage;
        debugLog.Status__c = validateAndSetStatus(request.status);
        debugLog.Variables_JSON__c = sanitizeVariablesJSON(request.variablesJSON);
        debugLog.Session_ID__c = String.isNotBlank(request.sessionId) ? request.sessionId : generateSessionId();
        debugLog.User__c = UserInfo.getUserId();
        debugLog.Timestamp__c = System.now();
        debugLog.Error_Message__c = request.errorMessage;
        debugLog.Record_ID__c = request.recordId;
        debugLog.Log_Level__c = validateAndSetLogLevel(request.logLevel);
        debugLog.Element_Type__c = request.elementType;
        debugLog.Execution_Time_ms__c = calculateExecutionTime();
        
        return debugLog;
    }
    
    public static List<FDL_Flow_Debug_Log__c> getDebugLogs(String flowName, String sessionId, Integer limitRecords) {
        Integer recordLimit = (limitRecords != null && limitRecords > 0) ? limitRecords : DEFAULT_LIMIT;
        
        String query = 'SELECT Id, Name, Flow_Name__c, Flow_Version__c, Stage__c, Status__c, ' +
                      'Variables_JSON__c, Session_ID__c, User__c, Timestamp__c, Error_Message__c, ' +
                      'Record_ID__c, Log_Level__c, Element_Type__c, Execution_Time_ms__c ' +
                      'FROM FDL_Flow_Debug_Log__c ';
        
        List<String> conditions = new List<String>();
        
        if (String.isNotBlank(flowName)) {
            conditions.add('Flow_Name__c = :flowName');
        }
        
        if (String.isNotBlank(sessionId)) {
            conditions.add('Session_ID__c = :sessionId');
        }
        
        if (!conditions.isEmpty()) {
            query += 'WHERE ' + String.join(conditions, ' AND ') + ' ';
        }
        
        query += 'ORDER BY Timestamp__c DESC LIMIT :recordLimit';
        
        return Database.query(query);
    }
    
    public static List<FDL_Flow_Debug_Log__c> getRecentErrorLogs(Integer limitRecords) {
        Integer recordLimit = (limitRecords != null && limitRecords > 0) ? limitRecords : DEFAULT_LIMIT;
        
        return [
            SELECT Id, Name, Flow_Name__c, Flow_Version__c, Stage__c, Status__c,
                   Variables_JSON__c, Session_ID__c, User__c, Timestamp__c, Error_Message__c,
                   Record_ID__c, Log_Level__c, Element_Type__c, Execution_Time_ms__c
            FROM FDL_Flow_Debug_Log__c
            WHERE Status__c = 'Error' OR Log_Level__c = 'ERROR'
            ORDER BY Timestamp__c DESC
            LIMIT :recordLimit
        ];
    }
    
    public static List<FDL_Flow_Debug_Log__c> getLogsByDateRange(Date startDate, Date endDate, String flowName, String sessionId) {
        String query = 'SELECT Id, Name, Flow_Name__c, Flow_Version__c, Stage__c, Status__c, ' +
                      'Variables_JSON__c, Session_ID__c, User__c, Timestamp__c, Error_Message__c, ' +
                      'Record_ID__c, Log_Level__c, Element_Type__c, Execution_Time_ms__c ' +
                      'FROM FDL_Flow_Debug_Log__c ';
        
        List<String> conditions = new List<String>();
        
        if (startDate != null) {
            conditions.add('DAY_ONLY(Timestamp__c) >= :startDate');
        }
        
        if (endDate != null) {
            conditions.add('DAY_ONLY(Timestamp__c) <= :endDate');
        }
        
        if (String.isNotBlank(flowName)) {
            conditions.add('Flow_Name__c = :flowName');
        }
        
        if (String.isNotBlank(sessionId)) {
            conditions.add('Session_ID__c = :sessionId');
        }
        
        if (!conditions.isEmpty()) {
            query += 'WHERE ' + String.join(conditions, ' AND ') + ' ';
        }
        
        query += 'ORDER BY Timestamp__c DESC';
        
        return Database.query(query);
    }
    
    public static Boolean clearOldLogs(Integer daysToKeep) {
        Integer safeDaysToKeep = (daysToKeep != null && daysToKeep > 0) ? daysToKeep : DEFAULT_DAYS_TO_KEEP;
        
        Date cutoffDate = System.today().addDays(-safeDaysToKeep);
        
        List<FDL_Flow_Debug_Log__c> oldLogs = [
            SELECT Id 
            FROM FDL_Flow_Debug_Log__c 
            WHERE DAY_ONLY(Timestamp__c) < :cutoffDate
            LIMIT 10000
        ];
        
        if (!oldLogs.isEmpty()) {
            delete oldLogs;
            return true;
        }
        
        return false;
    }
    
    public static Map<String, Object> getDebugStatistics() {
        Map<String, Object> stats = new Map<String, Object>();
        
        AggregateResult[] results = [
            SELECT COUNT(Id) totalLogs,
                   COUNT_DISTINCT(Flow_Name__c) uniqueFlows,
                   COUNT_DISTINCT(Session_ID__c) uniqueSessions
            FROM FDL_Flow_Debug_Log__c
            WHERE DAY_ONLY(Timestamp__c) = TODAY
        ];
        
        if (!results.isEmpty()) {
            stats.put('totalLogsToday', results[0].get('totalLogs'));
            stats.put('uniqueFlowsToday', results[0].get('uniqueFlows'));
            stats.put('uniqueSessionsToday', results[0].get('uniqueSessions'));
        }
        
        AggregateResult[] errorResults = [
            SELECT COUNT(Id) errorCount
            FROM FDL_Flow_Debug_Log__c
            WHERE (Status__c = 'Error' OR Log_Level__c = 'ERROR')
            AND DAY_ONLY(Timestamp__c) = TODAY
        ];
        
        if (!errorResults.isEmpty()) {
            stats.put('errorLogsToday', errorResults[0].get('errorCount'));
        }
        
        return stats;
    }
    
    private static String validateAndSetStatus(String status) {
        Set<String> validStatuses = new Set<String>{'Success', 'Error', 'Warning', 'Info'};
        
        if (String.isBlank(status)) {
            return 'Info';
        }
        
        String normalizedStatus = status.toLowerCase().capitalize();
        return validStatuses.contains(normalizedStatus) ? normalizedStatus : 'Info';
    }
    
    private static String validateAndSetLogLevel(String logLevel) {
        Set<String> validLogLevels = new Set<String>{'DEBUG', 'INFO', 'WARN', 'ERROR'};
        
        if (String.isBlank(logLevel)) {
            return 'INFO';
        }
        
        String normalizedLogLevel = logLevel.toUpperCase();
        return validLogLevels.contains(normalizedLogLevel) ? normalizedLogLevel : 'INFO';
    }
    
    private static String sanitizeVariablesJSON(String variablesJSON) {
        if (String.isBlank(variablesJSON)) {
            return null;
        }
        
        String sanitized = variablesJSON;
        
        if (sanitized.length() > 131072) {
            sanitized = sanitized.substring(0, 131069) + '...';
        }
        
        try {
            JSON.deserializeUntyped(sanitized);
            return sanitized;
        } catch (Exception e) {
            return '{"error": "Invalid JSON provided", "original_length": ' + variablesJSON.length() + '}';
        }
    }
    
    private static String generateSessionId() {
        return 'FDL_' + System.currentTimeMillis() + '_' + UserInfo.getUserId().substring(0, 8);
    }
    
    private static Decimal calculateExecutionTime() {
        return System.currentTimeMillis();
    }
}