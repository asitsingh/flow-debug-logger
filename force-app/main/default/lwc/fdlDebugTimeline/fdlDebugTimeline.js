import { LightningElement, api, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFlowDebugLogs from '@salesforce/apex/FDL_FlowDebugController.getFlowDebugLogs';

export default class FdlDebugTimeline extends LightningElement {
    @api sessionId = '';
    @api showPerformanceMetrics = false;
    @api autoExpand = false;

    @track timelineItems = [];
    @track sessionInfo = null;
    @track isLoading = false;
    @track expandedItems = new Set();

    wiredLogsResult;

    connectedCallback() {
        if (this.sessionId) {
            this.loadTimelineData();
        }
    }

    @wire(getFlowDebugLogs, {
        sessionId: '$sessionId',
        limitCount: 1000,
        sortBy: 'Timestamp__c',
        sortDirection: 'asc'
    })
    wiredLogs(result) {
        this.wiredLogsResult = result;
        if (result.data) {
            this.processTimelineData(result.data);
            this.isLoading = false;
        } else if (result.error) {
            this.handleError('Error loading timeline', result.error);
            this.isLoading = false;
        }
    }

    processTimelineData(logs) {
        if (!logs || logs.length === 0) {
            this.timelineItems = [];
            this.sessionInfo = null;
            return;
        }

        this.sessionInfo = this.calculateSessionInfo(logs);
        this.timelineItems = logs.map((log, index) => this.createTimelineItem(log, index));

        if (this.autoExpand) {
            this.expandErrorItems();
        }
    }

    calculateSessionInfo(logs) {
        const firstLog = logs[0];
        const lastLog = logs[logs.length - 1];
        
        const startTime = new Date(firstLog.Timestamp__c).getTime();
        const endTime = new Date(lastLog.Timestamp__c).getTime();
        const totalDuration = endTime - startTime;

        const statuses = logs.map(log => log.Status__c);
        const hasErrors = statuses.includes('Error');
        const hasWarnings = statuses.includes('Warning');
        
        let overallStatus = 'Success';
        let statusClass = 'status-success';
        
        if (hasErrors) {
            overallStatus = 'Error';
            statusClass = 'status-error';
        } else if (hasWarnings) {
            overallStatus = 'Warning';
            statusClass = 'status-warning';
        }

        return {
            sessionId: firstLog.Session_ID__c,
            flowName: firstLog.Flow_Name__c,
            totalDuration: totalDuration,
            totalSteps: logs.length,
            overallStatus: overallStatus,
            statusClass: statusClass
        };
    }

    createTimelineItem(log, index) {
        const status = log.Status__c || 'Info';
        const isExpanded = this.expandedItems.has(log.Id);
        const hasVariables = log.Variables_JSON__c && log.Variables_JSON__c.trim() !== '';
        const isSubflow = log.Parent_Log__c != null;

        const item = {
            id: log.Id,
            stage: log.Stage__c || `Step ${index + 1}`,
            elementType: log.Element_Type__c || 'Flow Element',
            status: status,
            timestamp: log.Timestamp__c,
            formattedTimestamp: this.formatTimestamp(log.Timestamp__c),
            executionTime: log.Execution_Time_ms__c,
            errorMessage: log.Error_Message__c,
            user: log.User__r?.Name || 'System',
            logLevel: log.Log_Level__c,
            recordId: log.Record_ID__c,
            flowVersion: log.Flow_Version__c,
            variablesJson: log.Variables_JSON__c,
            isExpanded: isExpanded,
            hasVariables: hasVariables,
            isSubflow: isSubflow,
            
            // UI properties
            containerClass: this.getContainerClass(status, isExpanded),
            pointClass: this.getPointClass(status),
            iconName: this.getIconName(status, log.Element_Type__c),
            expandIcon: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
            toggleExpanded: () => this.toggleExpanded(log.Id)
        };

        if (this.showPerformanceMetrics && item.executionTime) {
            const performanceData = this.getPerformanceData(item.executionTime);
            item.performanceClass = performanceData.class;
            item.performanceLabel = performanceData.label;
        }

        return item;
    }

    getContainerClass(status, isExpanded) {
        const baseClass = 'timeline-item';
        const statusClass = `timeline-item-${status.toLowerCase()}`;
        const expandedClass = isExpanded ? 'expanded' : '';
        
        return `${baseClass} ${statusClass} ${expandedClass}`.trim();
    }

    getPointClass(status) {
        return `timeline-point-${status.toLowerCase()}`;
    }

    getIconName(status, elementType) {
        // Element type specific icons
        if (elementType) {
            const type = elementType.toLowerCase();
            if (type.includes('decision')) return 'utility:diamond';
            if (type.includes('assignment')) return 'utility:assignment';
            if (type.includes('screen')) return 'utility:screen';
            if (type.includes('record')) return 'utility:record';
            if (type.includes('email')) return 'utility:email';
            if (type.includes('approval')) return 'utility:approval';
            if (type.includes('collection')) return 'utility:collection_variable';
            if (type.includes('loop')) return 'utility:loop';
            if (type.includes('subflow')) return 'utility:flow';
        }

        // Status based icons
        switch (status.toLowerCase()) {
            case 'success': return 'utility:success';
            case 'error': return 'utility:error';
            case 'warning': return 'utility:warning';
            case 'info': return 'utility:info';
            default: return 'utility:flow';
        }
    }

    getPerformanceData(executionTime) {
        if (executionTime < 100) {
            return { class: 'performance-fast', label: 'Fast' };
        } else if (executionTime < 1000) {
            return { class: '', label: 'Normal' };
        } else if (executionTime < 5000) {
            return { class: 'performance-slow', label: 'Slow' };
        } else {
            return { class: 'performance-very-slow', label: 'Very Slow' };
        }
    }

    formatTimestamp(timestamp) {
        const date = new Date(timestamp);
        return date.toLocaleString('en-US', {
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit',
            fractionalSecondDigits: 3
        });
    }

    expandErrorItems() {
        this.timelineItems.forEach(item => {
            if (item.status === 'Error' || item.errorMessage) {
                this.expandedItems.add(item.id);
                item.isExpanded = true;
                item.expandIcon = 'utility:chevrondown';
                item.containerClass = this.getContainerClass(item.status, true);
            }
        });
    }

    toggleExpanded(itemId) {
        const isCurrentlyExpanded = this.expandedItems.has(itemId);
        
        if (isCurrentlyExpanded) {
            this.expandedItems.delete(itemId);
        } else {
            this.expandedItems.add(itemId);
        }

        // Update the specific item
        this.timelineItems = this.timelineItems.map(item => {
            if (item.id === itemId) {
                const isExpanded = this.expandedItems.has(itemId);
                return {
                    ...item,
                    isExpanded: isExpanded,
                    expandIcon: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
                    containerClass: this.getContainerClass(item.status, isExpanded)
                };
            }
            return item;
        });
    }

    get hasTimelineItems() {
        return this.timelineItems && this.timelineItems.length > 0;
    }

    async handleRefresh() {
        try {
            await this.loadTimelineData();
        } catch (error) {
            this.handleError('Error refreshing timeline', error);
        }
    }

    handleExpandAll() {
        this.timelineItems.forEach(item => {
            this.expandedItems.add(item.id);
        });

        this.timelineItems = this.timelineItems.map(item => ({
            ...item,
            isExpanded: true,
            expandIcon: 'utility:chevrondown',
            containerClass: this.getContainerClass(item.status, true)
        }));
    }

    handleCollapseAll() {
        this.expandedItems.clear();

        this.timelineItems = this.timelineItems.map(item => ({
            ...item,
            isExpanded: false,
            expandIcon: 'utility:chevronright',
            containerClass: this.getContainerClass(item.status, false)
        }));
    }

    async loadTimelineData() {
        this.isLoading = true;
        try {
            const result = await getFlowDebugLogs({
                sessionId: this.sessionId,
                limitCount: 1000,
                sortBy: 'Timestamp__c',
                sortDirection: 'asc'
            });
            this.processTimelineData(result);
            this.isLoading = false;
        } catch (error) {
            this.isLoading = false;
            throw error;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    handleError(title, error) {
        console.error(title, error);
        let message = 'An unknown error occurred';
        
        if (error && error.body) {
            if (error.body.message) {
                message = error.body.message;
            } else if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                message = error.body.pageErrors[0].message;
            }
        } else if (error && error.message) {
            message = error.message;
        }
        
        this.showToast(title, message, 'error');
    }
}