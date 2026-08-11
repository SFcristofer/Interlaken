import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getQuoteLineItems from '@salesforce/apex/TECHQuoteLineItemRentaController.getQuoteLineItems';
import updateRentaLines from '@salesforce/apex/TECHQuoteLineItemRentaController.updateRentaLines';

export default class ModificarProductosRenta extends LightningElement {
    @api quoteId;

    lines = [];
    isLoading = false;
    isSaving = false;

    connectedCallback() {
        this.loadLines();
    }

    get hasLines() {
        return this.lines.length > 0;
    }

    get isSaveDisabled() {
        return this.isSaving || this.lines.length === 0;
    }

    async loadLines() {
        this.isLoading = true;
        try {
            const data = await getQuoteLineItems({ quoteId: this.quoteId });
            this.lines = data.map((line) => ({ ...line }));
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // ---------- Edición de líneas ----------

    handleLineChange(event) {
        const lineId = event.target.dataset.id;
        const field = event.target.dataset.field;
        let value = event.target.value;

        if (field === 'quantity' || field === 'capturedPrice' || field === 'factor' || field === 'discount' || field === 'mensualidad') {
            value = value ? Number(value) : null;
        }

        this.lines = this.lines.map((line) => {
            if (line.id !== lineId) {
                return line;
            }
            const updated = { ...line, [field]: value };
            updated.totalPrice = this.calcTotal(updated.capturedPrice, updated.quantity, updated.factor, updated.discount);
            return updated;
        });
    }

    // Total de preview (antes de guardar). El total real (TotalPrice) lo recalcula
    // Salesforce tras el update y se refleja al refrescar la tabla principal.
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
        // Mapear con parseFloat primero, luego validar
        const payload = this.lines.map((l) => ({
            id: l.id,
            capturedPrice: parseFloat(l.capturedPrice),
            quantity: parseFloat(l.quantity),
            factor: parseFloat(l.factor),
            mensualidad: l.mensualidad ? parseFloat(l.mensualidad) : null,
            discount: l.discount ? parseFloat(l.discount) : 0,
            direccion: l.direccion || null,
            tiempoEntrega: l.tiempoEntrega || null
        }));

        const invalid = payload.find((l) => isNaN(l.factor) || l.factor <= 0);
        if (invalid) {
            const name = this.lines.find((sl) => sl.id === invalid.id)?.productName || 'Producto Desconocido';
            this.showToast('Error', `El Factor de "${name}" debe ser mayor a 0.`, 'error');
            return;
        }

        this.isSaving = true;
        try {
            await updateRentaLines({ linesJson: JSON.stringify(payload) });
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