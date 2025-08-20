public with sharing class FDL_FlowDebugController {
    
    public class FlowDebugRequest {
        @InvocableVariable(label='Flow API Name' description='Name of the Flow being debugged' required=true)
        public String flowName;
        
        @InvocableVariable(label='Flow Version' description='Version of the Flow')
        public String flowVersion;
        
        @InvocableVariable(label='Stage' description='Current stage or element in the Flow')
        public String stage;
        
        @InvocableVariable(label='Status' description='Status of the execution')
        public String status;
        
        @InvocableVariable(label='Variables JSON' description='JSON representation of Flow variables')
        public String variablesJSON;
        
        @InvocableVariable(label='Session ID' description='Unique identifier for grouping related logs')
        public String sessionId;
        
        @InvocableVariable(label='Error Message' description='Error message if any')
        public String errorMessage;
        
        @InvocableVariable(label='Record ID' description='Related record ID if applicable')
        public String recordId;
        
        @InvocableVariable(label='Log Level' description='Log level: DEBUG, INFO, WARN, ERROR')
        public String logLevel;
        
        @InvocableVariable(label='Element Type' description='Type of Flow element')
        public String elementType;
    }
    
    public class FlowDebugResponse {
        @InvocableVariable(label='Success' description='Whether the logging was successful')
        public Boolean success;
        
        @InvocableVariable(label='Debug Log ID' description='ID of the created debug log record')
        public String debugLogId;
        
        @InvocableVariable(label='Error Message' description='Error message if logging failed')
        public String errorMessage;
    }
    
    @InvocableMethod(label='Log Flow Execution' description='Creates a debug log entry for Flow execution')
    public static List<FlowDebugResponse> logFlowExecution(List<FlowDebugRequest> requests) {
        List<FlowDebugResponse> responses = new List<FlowDebugResponse>();
        
        if (requests == null || requests.isEmpty()) {
            FlowDebugResponse errorResponse = new FlowDebugResponse();
            errorResponse.success = false;
            errorResponse.errorMessage = 'No debug requests provided';
            responses.add(errorResponse);
            return responses;
        }
        
        try {
            List<FDL_Flow_Debug_Log__c> debugLogs = new List<FDL_Flow_Debug_Log__c>();
            
            for (FlowDebugRequest request : requests) {
                FDL_Flow_Debug_Log__c debugLog = FDL_FlowDebugService.createDebugLog(request);
                debugLogs.add(debugLog);
            }
            
            if (!debugLogs.isEmpty()) {
                insert debugLogs;
                
                for (Integer i = 0; i < debugLogs.size(); i++) {
                    FlowDebugResponse response = new FlowDebugResponse();
                    response.success = true;
                    response.debugLogId = debugLogs[i].Id;
                    responses.add(response);
                }
            }
            
        } catch (Exception e) {
            for (FlowDebugRequest request : requests) {
                FlowDebugResponse errorResponse = new FlowDebugResponse();
                errorResponse.success = false;
                errorResponse.errorMessage = 'Error logging flow execution: ' + e.getMessage();
                responses.add(errorResponse);
            }
        }
        
        return responses;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<FDL_Flow_Debug_Log__c> getFlowDebugLogs(String flowName, String sessionId, Integer limitRecords) {
        try {
            return FDL_FlowDebugService.getDebugLogs(flowName, sessionId, limitRecords);
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving debug logs: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<FDL_Flow_Debug_Log__c> getRecentErrorLogs(Integer limitRecords) {
        try {
            return FDL_FlowDebugService.getRecentErrorLogs(limitRecords);
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving error logs: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String exportDebugLogs(String flowName, String sessionId, Date startDate, Date endDate) {
        try {
            return FDL_FlowDebugDataExport.exportToCSV(flowName, sessionId, startDate, endDate);
        } catch (Exception e) {
            throw new AuraHandledException('Error exporting debug logs: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Boolean clearOldLogs(Integer daysToKeep) {
        try {
            return FDL_FlowDebugService.clearOldLogs(daysToKeep);
        } catch (Exception e) {
            throw new AuraHandledException('Error clearing old logs: ' + e.getMessage());
        }
    }
}