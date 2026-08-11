import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getQuoteContext from '@salesforce/apex/TECHQuoteLineItemRentaController.getQuoteContext';
import getActivePricebooks from '@salesforce/apex/TECHQuoteLineItemRentaController.getActivePricebooks';
import assignPricebook from '@salesforce/apex/TECHQuoteLineItemRentaController.assignPricebook';
import searchPricebookEntries from '@salesforce/apex/TECHQuoteLineItemRentaController.searchPricebookEntries';
import insertRentaLines from '@salesforce/apex/TECHQuoteLineItemRentaController.insertRentaLines';

const DEFAULT_FACTOR = 1;
const SEARCH_DELAY = 350;

export default class TechAgregarProductosRenta extends LightningElement {
    @api quoteId;

    // Paso actual: 'pricebook' o 'products'
    currentStep = '';
    isLoadingPricebooks = false;
    pricebookOptions = [];
    selectedPricebookId = '';

    searchTerm = '';
    searchResults = [];
    selectedLines = [];
    isSearching = false;
    isSaving = false;

    searchTimeout;

    // ---------- Getters ----------

    get showPricebookStep() {
        return this.currentStep === 'pricebook';
    }

    get showProductStep() {
        return this.currentStep === 'products';
    }

    get isPricebookNextDisabled() {
        return !this.selectedPricebookId;
    }

    get hasSearchResults() {
        return this.searchResults.length > 0;
    }

    get hasSelectedLines() {
        return this.selectedLines.length > 0;
    }

    get isSaveDisabled() {
        return this.isSaving || this.selectedLines.length === 0;
    }

    // ---------- Init ----------

    async connectedCallback() {
        try {
            const ctx = await getQuoteContext({ quoteId: this.quoteId });
            if (ctx.pricebook2Id) {
                // Ya tiene Pricebook asignado → directo a productos
                this.currentStep = 'products';
            } else {
                // Sin Pricebook → mostrar selector
                this.currentStep = 'pricebook';
                await this.loadPricebooks();
            }
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        }
    }

    // ---------- Paso 1: Pricebook ----------

    async loadPricebooks() {
        this.isLoadingPricebooks = true;
        try {
            const pbs = await getActivePricebooks();
            this.pricebookOptions = pbs.map((pb) => ({
                label: pb.name,
                value: pb.id
            }));
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isLoadingPricebooks = false;
        }
    }

    handlePricebookChange(event) {
        this.selectedPricebookId = event.detail.value;
    }

    async handlePricebookNext() {
        try {
            await assignPricebook({
                quoteId: this.quoteId,
                pricebookId: this.selectedPricebookId
            });
            this.currentStep = 'products';
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        }
    }

    // ---------- Paso 2: Búsqueda ----------

    handleSearchChange(event) {
        this.searchTerm = event.target.value;

        clearTimeout(this.searchTimeout);
        if (!this.searchTerm || this.searchTerm.length < 2) {
            this.searchResults = [];
            return;
        }

        this.searchTimeout = setTimeout(() => {
            this.runSearch();
        }, SEARCH_DELAY);
    }

    async runSearch() {
        this.isSearching = true;
        try {
            const results = await searchPricebookEntries({
                quoteId: this.quoteId,
                searchTerm: this.searchTerm
            });

            const selectedIds = new Set(this.selectedLines.map((l) => l.pricebookEntryId));

            this.searchResults = results.map((r) => ({
                ...r,
                selected: selectedIds.has(r.pricebookEntryId)
            }));
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isSearching = false;
        }
    }

    // ---------- Selección de productos ----------

    handleToggleSelect(event) {
        const pbeId = event.target.dataset.id;
        const checked = event.target.checked;

        this.searchResults = this.searchResults.map((r) =>
            r.pricebookEntryId === pbeId ? { ...r, selected: checked } : r
        );

        if (checked) {
            const product = this.searchResults.find((r) => r.pricebookEntryId === pbeId);
            if (product && !this.selectedLines.some((l) => l.pricebookEntryId === pbeId)) {
                this.selectedLines = [
                    ...this.selectedLines,
                    {
                        pricebookEntryId: product.pricebookEntryId,
                        productId: product.productId,
                        productName: product.productName,
                        listPrice: product.listPrice,
                        capturedPrice: product.listPrice,
                        quantity: 1,
                        factor: DEFAULT_FACTOR,
                        mensualidad: '',
                        discount: null,
                        tiempoEntrega: product.tiempoEntrega,
                        direccion: '',
                        totalPrice: this.calcTotal(product.listPrice, 1, DEFAULT_FACTOR, null)
                    }
                ];
            }
        } else {
            this.selectedLines = this.selectedLines.filter((l) => l.pricebookEntryId !== pbeId);
        }
    }

    handleRemoveLine(event) {
        const pbeId = event.currentTarget.dataset.id;
        this.selectedLines = this.selectedLines.filter((l) => l.pricebookEntryId !== pbeId);

        this.searchResults = this.searchResults.map((r) =>
            r.pricebookEntryId === pbeId ? { ...r, selected: false } : r
        );
    }

    // ---------- Edición de líneas seleccionadas ----------

    handleLineChange(event) {
        const pbeId = event.target.dataset.id;
        const field = event.target.dataset.field;
        let value = event.target.value;

        if (field === 'quantity' || field === 'capturedPrice' || field === 'factor' || field === 'discount' || field === 'mensualidad') {
            value = value ? Number(value) : null;
        }

        this.selectedLines = this.selectedLines.map((line) => {
            if (line.pricebookEntryId !== pbeId) {
                return line;
            }
            const updated = { ...line, [field]: value };
            updated.totalPrice = this.calcTotal(updated.capturedPrice, updated.quantity, updated.factor, updated.discount);
            return updated;
        });
    }

    calcTotal(capturedPrice, quantity, factor, discount) {
        if (!capturedPrice || !quantity || !factor) {
            return 0;
        }
        let base = (capturedPrice / factor) * quantity;
        if (discount && discount > 0) {
            base = base * (1 - (discount / 100));
        }
        return base;
    }

    // ---------- Guardar / Cerrar ----------

    async handleSave() {
        const payload = this.selectedLines.map((l) => ({
            pricebookEntryId: l.pricebookEntryId,
            productId: l.productId,
            capturedPrice: parseFloat(l.capturedPrice),
            quantity: parseFloat(l.quantity),
            factor: parseFloat(l.factor),
            mensualidad: l.mensualidad ? parseFloat(l.mensualidad) : null,
            discount: l.discount ? parseFloat(l.discount) : 0,
            tiempoEntrega: l.tiempoEntrega || null,
            direccion: l.direccion || null
        }));

        const invalid = payload.find((l) => isNaN(l.factor) || l.factor <= 0);
        if (invalid) {
            const name = this.selectedLines.find(
                (sl) => sl.pricebookEntryId === invalid.pricebookEntryId
            )?.productName || '';
            this.showToast('Error', `El Factor de "${name}" debe ser mayor a 0.`, 'error');
            return;
        }

        this.isSaving = true;
        try {
            await insertRentaLines({ quoteId: this.quoteId, linesJson: JSON.stringify(payload) });
            this.dispatchEvent(new CustomEvent('saved'));
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isSaving = false;
        }
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    // ---------- Helpers ----------

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(error) {
        if (error?.body?.message) {
            return error.body.message;
        }
        return 'Ocurrió un error inesperado.';
    }
}