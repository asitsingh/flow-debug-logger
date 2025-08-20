import { LightningElement, api, track } from 'lwc';

export default class FdlVariableTreeNode extends LightningElement {
    @api nodeData = {};
    @api searchTerm = '';
    @api compactView = false;
    @api maxExpandDepth = 2;

    get nodeHeaderClass() {
        const baseClass = 'variable-node-header';
        const highlightClass = this.isHighlighted ? 'highlighted' : '';
        return `${baseClass} ${highlightClass}`.trim();
    }

    get expandIcon() {
        return this.nodeData.isExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get expandIconClass() {
        const baseClass = 'expand-icon';
        const expandedClass = this.nodeData.isExpanded ? 'expanded' : '';
        return `${baseClass} ${expandedClass}`.trim();
    }

    get valueClass() {
        const baseClass = 'variable-value';
        const typeClass = `variable-value-${this.nodeData.type}`;
        return `${baseClass} ${typeClass}`.trim();
    }

    get childrenClass() {
        const baseClass = 'variable-children';
        const compactClass = this.compactView ? 'compact' : '';
        return `${baseClass} ${compactClass}`.trim();
    }

    get showChildren() {
        return this.nodeData.isExpandable && this.nodeData.isExpanded && this.nodeData.children.length > 0;
    }

    get showCollectionIndicator() {
        return this.nodeData.isExpandable && !this.nodeData.isExpanded;
    }

    get collectionIndicator() {
        if (this.nodeData.type === 'array') {
            return `[${this.nodeData.children.length}]`;
        } else if (this.nodeData.type === 'object') {
            const count = this.nodeData.children.length;
            return `{${count} ${count === 1 ? 'property' : 'properties'}}`;
        }
        return '';
    }

    get isHighlighted() {
        if (!this.searchTerm) return false;
        const searchLower = this.searchTerm.toLowerCase();
        return (
            this.nodeData.name.toLowerCase().includes(searchLower) ||
            this.nodeData.type.toLowerCase().includes(searchLower) ||
            String(this.nodeData.displayValue).toLowerCase().includes(searchLower)
        );
    }

    get highlightedName() {
        return this.highlightText(this.nodeData.name);
    }

    get highlightedValue() {
        return this.highlightText(this.nodeData.displayValue);
    }

    highlightText(text) {
        if (!this.searchTerm || !text) return text;
        
        const searchLower = this.searchTerm.toLowerCase();
        const textLower = text.toLowerCase();
        const index = textLower.indexOf(searchLower);
        
        if (index === -1) return text;
        
        const before = text.substring(0, index);
        const match = text.substring(index, index + this.searchTerm.length);
        const after = text.substring(index + this.searchTerm.length);
        
        return `${before}<span class="search-highlight">${match}</span>${after}`;
    }

    handleToggleExpand(event) {
        if (!this.nodeData.isExpandable) return;
        
        event.stopPropagation();
        
        this.nodeData.isExpanded = !this.nodeData.isExpanded;
        
        // Trigger a re-render by updating the nodeData reference
        this.nodeData = { ...this.nodeData };
    }

    handleKeyDown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.handleToggleExpand(event);
        }
    }

    handleNameClick(event) {
        event.stopPropagation();
        this.dispatchValueClickEvent();
    }

    handleValueClick(event) {
        event.stopPropagation();
        this.dispatchValueClickEvent();
    }

    handleChildValueClick(event) {
        // Bubble up the value click event from child nodes
        this.dispatchEvent(new CustomEvent('valueclick', {
            detail: event.detail,
            bubbles: true
        }));
    }

    dispatchValueClickEvent() {
        this.dispatchEvent(new CustomEvent('valueclick', {
            detail: {
                name: this.nodeData.name,
                type: this.nodeData.type,
                value: this.nodeData.value,
                displayValue: this.nodeData.displayValue,
                formattedValue: this.nodeData.formattedValue,
                key: this.nodeData.key
            },
            bubbles: true
        }));
    }
}