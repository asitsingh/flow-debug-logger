import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class FdlVariableViewer extends LightningElement {
    @api compactView = false;
    @api showJsonView = false;
    @api maxExpandDepth = 2;

    @track searchTerm = '';
    @track isTreeView = true;
    @track isJsonView = false;
    @track variables = [];
    @track filteredVariables = [];
    @track showVariableModal = false;
    @track selectedVariable = null;
    @track showCopySuccess = false;

    connectedCallback() {
        this.processVariables();
    }

    renderedCallback() {
        if (this.isJsonView) {
            this.highlightJson();
        }
    }

    _logData = null;

    @api
    get logData() {
        return this._logData;
    }

    set logData(value) {
        this._logData = value;
        this.processVariables();
    }

    processVariables() {
        if (!this.logData || !this.logData.Variables_JSON__c) {
            this.variables = [];
            this.filteredVariables = [];
            return;
        }

        try {
            const parsedVariables = JSON.parse(this.logData.Variables_JSON__c);
            this.variables = this.convertToTreeStructure(parsedVariables);
            this.applySearch();
        } catch (error) {
            console.error('Error parsing variables JSON:', error);
            this.variables = [{
                key: 'parse_error',
                name: 'Parse Error',
                type: 'error',
                value: 'Invalid JSON format',
                rawValue: this.logData.Variables_JSON__c,
                isExpandable: false,
                isExpanded: false,
                children: []
            }];
            this.filteredVariables = [...this.variables];
        }
    }

    convertToTreeStructure(obj, parentKey = '', depth = 0) {
        const result = [];
        
        for (const [key, value] of Object.entries(obj)) {
            const fullKey = parentKey ? `${parentKey}.${key}` : key;
            const node = this.createVariableNode(key, value, fullKey, depth);
            result.push(node);
        }
        
        return result;
    }

    createVariableNode(name, value, fullKey, depth) {
        const type = this.getVariableType(value);
        const isExpandable = type === 'object' || type === 'array';
        const isExpanded = isExpandable && depth < this.maxExpandDepth;
        
        const node = {
            key: fullKey,
            name: name,
            type: type,
            value: value,
            rawValue: value,
            displayValue: this.formatDisplayValue(value, type),
            formattedValue: this.formatValue(value),
            isExpandable: isExpandable,
            isExpanded: isExpanded,
            depth: depth,
            children: []
        };

        if (isExpandable && value) {
            if (type === 'array') {
                node.children = value.map((item, index) => 
                    this.createVariableNode(`[${index}]`, item, `${fullKey}[${index}]`, depth + 1)
                );
            } else if (type === 'object') {
                node.children = this.convertToTreeStructure(value, fullKey, depth + 1);
            }
        }

        return node;
    }

    getVariableType(value) {
        if (value === null) return 'null';
        if (value === undefined) return 'undefined';
        if (Array.isArray(value)) return 'array';
        if (typeof value === 'object') return 'object';
        if (typeof value === 'string') return 'string';
        if (typeof value === 'number') return 'number';
        if (typeof value === 'boolean') return 'boolean';
        return 'unknown';
    }

    formatDisplayValue(value, type) {
        switch (type) {
            case 'string':
                return `"${value}"`;
            case 'null':
                return 'null';
            case 'undefined':
                return 'undefined';
            case 'array':
                return `Array[${value.length}]`;
            case 'object':
                const keys = Object.keys(value);
                return `Object{${keys.length} ${keys.length === 1 ? 'property' : 'properties'}}`;
            default:
                return String(value);
        }
    }

    formatValue(value) {
        if (typeof value === 'object') {
            return JSON.stringify(value, null, 2);
        }
        return String(value);
    }

    get hasVariables() {
        return this.variables && this.variables.length > 0;
    }

    get formattedJsonContent() {
        if (!this.logData || !this.logData.Variables_JSON__c) {
            return '';
        }
        
        try {
            const parsed = JSON.parse(this.logData.Variables_JSON__c);
            return JSON.stringify(parsed, null, 2);
        } catch (error) {
            return this.logData.Variables_JSON__c;
        }
    }

    get treeViewVariant() {
        return this.isTreeView ? 'brand' : 'neutral';
    }

    get jsonViewVariant() {
        return this.isJsonView ? 'brand' : 'neutral';
    }

    handleTreeViewClick() {
        this.isTreeView = true;
        this.isJsonView = false;
    }

    handleJsonViewClick() {
        this.isTreeView = false;
        this.isJsonView = true;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.debounceSearch();
    }

    debounceSearch() {
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }
        
        this.searchTimeout = setTimeout(() => {
            this.applySearch();
        }, 300);
    }

    applySearch() {
        if (!this.searchTerm) {
            this.filteredVariables = [...this.variables];
            return;
        }

        const searchLower = this.searchTerm.toLowerCase();
        this.filteredVariables = this.filterVariables(this.variables, searchLower);
    }

    filterVariables(variables, searchTerm) {
        const filtered = [];
        
        for (const variable of variables) {
            const matches = this.variableMatches(variable, searchTerm);
            const childMatches = this.filterVariables(variable.children, searchTerm);
            
            if (matches || childMatches.length > 0) {
                const filteredVariable = {
                    ...variable,
                    children: childMatches,
                    isExpanded: matches || childMatches.length > 0
                };
                filtered.push(filteredVariable);
            }
        }
        
        return filtered;
    }

    variableMatches(variable, searchTerm) {
        return (
            variable.name.toLowerCase().includes(searchTerm) ||
            variable.type.toLowerCase().includes(searchTerm) ||
            String(variable.value).toLowerCase().includes(searchTerm)
        );
    }

    handleExpandAll() {
        this.expandAllNodes(this.filteredVariables, true);
        this.filteredVariables = [...this.filteredVariables];
    }

    handleCollapseAll() {
        this.expandAllNodes(this.filteredVariables, false);
        this.filteredVariables = [...this.filteredVariables];
    }

    expandAllNodes(nodes, expand) {
        for (const node of nodes) {
            if (node.isExpandable) {
                node.isExpanded = expand;
                this.expandAllNodes(node.children, expand);
            }
        }
    }

    handleVariableClick(event) {
        const variableData = event.detail;
        this.selectedVariable = variableData;
        this.showVariableModal = true;
    }

    closeVariableModal() {
        this.showVariableModal = false;
        this.selectedVariable = null;
    }

    async copyVariableValue() {
        if (this.selectedVariable && this.selectedVariable.formattedValue) {
            await this.copyToClipboard(this.selectedVariable.formattedValue);
            this.closeVariableModal();
        }
    }

    async handleCopyToClipboard() {
        const content = this.isJsonView ? this.formattedJsonContent : this.getTreeViewContent();
        await this.copyToClipboard(content);
    }

    getTreeViewContent() {
        return this.convertTreeToText(this.filteredVariables, 0);
    }

    convertTreeToText(nodes, depth) {
        let result = '';
        const indent = '  '.repeat(depth);
        
        for (const node of nodes) {
            result += `${indent}${node.name}: ${node.displayValue}\n`;
            if (node.isExpanded && node.children.length > 0) {
                result += this.convertTreeToText(node.children, depth + 1);
            }
        }
        
        return result;
    }

    async copyToClipboard(text) {
        try {
            await navigator.clipboard.writeText(text);
            this.showCopySuccessToast();
        } catch (error) {
            console.error('Failed to copy to clipboard:', error);
            this.showToast('Copy Failed', 'Unable to copy to clipboard', 'error');
        }
    }

    showCopySuccessToast() {
        this.showCopySuccess = true;
        setTimeout(() => {
            this.showCopySuccess = false;
        }, 3000);
    }

    highlightJson() {
        const jsonElement = this.template.querySelector('.json-content');
        if (jsonElement && this.formattedJsonContent) {
            const highlightedJson = this.addJsonSyntaxHighlighting(this.formattedJsonContent);
            jsonElement.innerHTML = highlightedJson;
        }
    }

    addJsonSyntaxHighlighting(json) {
        return json
            .replace(/("[\w\s-]+")(\s*:)/g, '<span class="json-key">$1</span>$2')
            .replace(/:(\s*)(".*?")/g, ': <span class="json-string">$2</span>')
            .replace(/:(\s*)(\d+\.?\d*)/g, ': <span class="json-number">$2</span>')
            .replace(/:(\s*)(true|false)/g, ': <span class="json-boolean">$2</span>')
            .replace(/:(\s*)(null)/g, ': <span class="json-null">$2</span>')
            .replace(/([{}[\],])/g, '<span class="json-punctuation">$1</span>');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }
}