import { LightningElement, api, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFlowDebugLogs from '@salesforce/apex/FDL_FlowDebugController.getFlowDebugLogs';
import exportDebugLogs from '@salesforce/apex/FDL_FlowDebugController.exportDebugLogs';
import clearOldLogs from '@salesforce/apex/FDL_FlowDebugController.clearOldLogs';

const COLUMNS = [
    {
        label: 'Timestamp',
        fieldName: 'Timestamp__c',
        type: 'date',
        typeAttributes: {
            year: 'numeric',
            month: '2-digit',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit'
        },
        sortable: true,
        cellAttributes: { class: 'timestamp-column' }
    },
    {
        label: 'Flow Name',
        fieldName: 'Flow_Name__c',
        type: 'text',
        sortable: true,
        cellAttributes: { class: 'flow-name-column' }
    },
    {
        label: 'Stage',
        fieldName: 'Stage__c',
        type: 'text',
        sortable: true,
        cellAttributes: { class: 'stage-column flow-stage' }
    },
    {
        label: 'Status',
        fieldName: 'Status__c',
        type: 'text',
        sortable: true,
        cellAttributes: { 
            class: { fieldName: 'statusClass' },
            alignment: 'center'
        }
    },
    {
        label: 'User',
        fieldName: 'UserName',
        type: 'text',
        sortable: true,
        cellAttributes: { class: 'user-column' }
    },
    {
        label: 'Execution Time (ms)',
        fieldName: 'Execution_Time_ms__c',
        type: 'number',
        sortable: true,
        cellAttributes: { 
            class: 'execution-time-column execution-time',
            alignment: 'right'
        }
    },
    {
        label: 'Session ID',
        fieldName: 'Session_ID__c',
        type: 'text',
        cellAttributes: { class: 'session-id' }
    },
    {
        label: 'Variables Preview',
        fieldName: 'variablesPreview',
        type: 'text',
        cellAttributes: { class: 'variables-preview' }
    },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: 'View Details', name: 'view_details' },
                { label: 'View Timeline', name: 'view_timeline' }
            ]
        }
    }
];

const STATUS_OPTIONS = [
    { label: 'Success', value: 'Success' },
    { label: 'Error', value: 'Error' },
    { label: 'Warning', value: 'Warning' },
    { label: 'Info', value: 'Info' }
];

export default class FdlDebugConsole extends LightningElement {
    @api flowNameFilter = '';
    @api refreshInterval = 30;
    @api maxRecords = 100;

    @track debugLogs = [];
    @track flowOptions = [];
    @track searchTerm = '';
    @track selectedFlow = '';
    @track selectedStatus = '';
    @track fromDate = '';
    @track toDate = '';
    @track realTimeEnabled = false;
    @track isLoading = false;
    @track showModal = false;
    @track selectedLog = null;
    @track showTimelineModal = false;
    @track selectedSessionId = '';
    @track selectedFlowName = '';
    @track sortedBy = 'Timestamp__c';
    @track sortedDirection = 'desc';
    @track currentPage = 1;
    @track pageSize = 50;

    columns = COLUMNS;
    statusOptions = STATUS_OPTIONS;
    refreshTimer = null;
    wiredLogsResult;

    connectedCallback() {
        this.selectedFlow = this.flowNameFilter || '';
        this.loadLogs();
    }

    disconnectedCallback() {
        if (this.refreshTimer) {
            clearInterval(this.refreshTimer);
        }
    }

    @wire(getFlowDebugLogs, {
        flowName: '$selectedFlow',
        status: '$selectedStatus',
        fromDate: '$fromDate',
        toDate: '$toDate',
        searchTerm: '$searchTerm',
        limitCount: '$maxRecords',
        sortBy: '$sortedBy',
        sortDirection: '$sortedDirection'
    })
    wiredLogs(result) {
        this.wiredLogsResult = result;
        if (result.data) {
            this.processLogData(result.data);
            this.isLoading = false;
        } else if (result.error) {
            this.handleError('Error loading logs', result.error);
            this.isLoading = false;
        }
    }

    processLogData(logs) {
        const flowNames = new Set();
        
        this.debugLogs = logs.map(log => {
            flowNames.add(log.Flow_Name__c);
            
            return {
                ...log,
                UserName: log.User__r?.Name || 'System',
                statusClass: this.getStatusClass(log.Status__c),
                variablesPreview: this.getVariablesPreview(log.Variables_JSON__c)
            };
        });

        this.flowOptions = [
            { label: 'All Flows', value: '' },
            ...Array.from(flowNames).sort().map(name => ({
                label: name,
                value: name
            }))
        ];
    }

    getStatusClass(status) {
        switch (status?.toLowerCase()) {
            case 'success': return 'status-success';
            case 'error': return 'status-error';
            case 'warning': return 'status-warning';
            case 'info': return 'status-info';
            default: return '';
        }
    }

    getVariablesPreview(variablesJson) {
        if (!variablesJson) return '';
        try {
            const variables = JSON.parse(variablesJson);
            const keys = Object.keys(variables);
            if (keys.length === 0) return 'No variables';
            if (keys.length <= 3) {
                return keys.join(', ');
            }
            return `${keys.slice(0, 3).join(', ')} +${keys.length - 3} more`;
        } catch (e) {
            return 'Invalid JSON';
        }
    }

    get hasLogs() {
        return this.debugLogs && this.debugLogs.length > 0;
    }

    get showPagination() {
        return this.debugLogs && this.debugLogs.length >= this.pageSize;
    }

    get currentPageLabel() {
        const start = (this.currentPage - 1) * this.pageSize + 1;
        const end = Math.min(this.currentPage * this.pageSize, this.debugLogs.length);
        return `${start}-${end} of ${this.debugLogs.length}`;
    }

    get isFirstPage() {
        return this.currentPage === 1;
    }

    get isLastPage() {
        return this.currentPage * this.pageSize >= this.debugLogs.length;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.debounceSearch();
    }

    handleFlowChange(event) {
        this.selectedFlow = event.detail.value;
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
    }

    handleFromDateChange(event) {
        this.fromDate = event.target.value;
    }

    handleToDateChange(event) {
        this.toDate = event.target.value;
    }

    handleRealTimeToggle(event) {
        this.realTimeEnabled = event.target.checked;
        if (this.realTimeEnabled) {
            this.startRealTimeUpdates();
        } else {
            this.stopRealTimeUpdates();
        }
    }

    handleSort(event) {
        this.sortedBy = event.detail.fieldName;
        this.sortedDirection = event.detail.sortDirection;
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        
        switch (actionName) {
            case 'view_details':
                this.viewLogDetails(row);
                break;
            case 'view_timeline':
                this.viewTimeline(row);
                break;
        }
    }

    async handleRefresh() {
        try {
            await this.loadLogs();
        } catch (error) {
            this.handleError('Error refreshing logs', error);
        }
    }

    handleExport() {
        this.exportLogs();
    }

    handleClearLogs() {
        this.clearLogs();
    }

    handlePrevious() {
        if (!this.isFirstPage) {
            this.currentPage -= 1;
        }
    }

    handleNext() {
        if (!this.isLastPage) {
            this.currentPage += 1;
        }
    }

    async loadLogs() {
        this.isLoading = true;
        try {
            const result = await getFlowDebugLogs({
                flowName: this.selectedFlow,
                status: this.selectedStatus,
                fromDate: this.fromDate,
                toDate: this.toDate,
                searchTerm: this.searchTerm,
                limitCount: this.maxRecords,
                sortBy: this.sortedBy,
                sortDirection: this.sortedDirection
            });
            this.processLogData(result);
            this.isLoading = false;
        } catch (error) {
            this.isLoading = false;
            throw error;
        }
    }

    startRealTimeUpdates() {
        if (this.refreshTimer) {
            clearInterval(this.refreshTimer);
        }
        
        this.refreshTimer = setInterval(async () => {
            try {
                await this.loadLogs();
            } catch (error) {
                console.error('Real-time update failed:', error);
            }
        }, this.refreshInterval * 1000);
    }

    stopRealTimeUpdates() {
        if (this.refreshTimer) {
            clearInterval(this.refreshTimer);
            this.refreshTimer = null;
        }
    }

    debounceSearch() {
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }
        
        this.searchTimeout = setTimeout(() => {
            this.currentPage = 1;
        }, 300);
    }

    viewLogDetails(log) {
        this.selectedLog = log;
        this.showModal = true;
    }

    viewTimeline(log) {
        this.selectedSessionId = log.Session_ID__c;
        this.selectedFlowName = log.Flow_Name__c;
        this.showTimelineModal = true;
    }

    closeModal() {
        this.showModal = false;
        this.selectedLog = null;
    }

    closeTimelineModal() {
        this.showTimelineModal = false;
        this.selectedSessionId = '';
        this.selectedFlowName = '';
    }

    async exportLogs() {
        try {
            this.isLoading = true;
            const result = await exportDebugLogs({
                flowName: this.selectedFlow,
                status: this.selectedStatus,
                fromDate: this.fromDate,
                toDate: this.toDate,
                searchTerm: this.searchTerm
            });
            
            this.downloadCSV(result, 'flow-debug-logs.csv');
            this.showToast('Success', 'Logs exported successfully', 'success');
        } catch (error) {
            this.handleError('Export failed', error);
        } finally {
            this.isLoading = false;
        }
    }

    async clearLogs() {
        try {
            const result = await clearOldLogs({ daysOld: 30 });
            this.showToast('Success', `${result} old logs cleared successfully`, 'success');
            await this.loadLogs();
        } catch (error) {
            this.handleError('Clear logs failed', error);
        }
    }

    downloadCSV(csvContent, filename) {
        const element = document.createElement('a');
        element.setAttribute('href', 'data:text/csv;charset=utf-8,' + encodeURIComponent(csvContent));
        element.setAttribute('download', filename);
        element.style.display = 'none';
        document.body.appendChild(element);
        element.click();
        document.body.removeChild(element);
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