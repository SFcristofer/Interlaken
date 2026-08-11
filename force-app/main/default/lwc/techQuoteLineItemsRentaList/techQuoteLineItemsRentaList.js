import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getQuoteLineItems from '@salesforce/apex/TECHQuoteLineItemRentaController.getQuoteLineItems';
import updateRentaLines from '@salesforce/apex/TECHQuoteLineItemRentaController.updateRentaLines';
import deleteRentaLine from '@salesforce/apex/TECHQuoteLineItemRentaController.deleteRentaLine';

const COLUMNS = [
    { label: 'Producto', fieldName: 'productName' },
    { label: 'Precio de Lista', fieldName: 'listPrice', type: 'currency' },
    { label: 'Precio de renta', fieldName: 'capturedPrice', type: 'currency', editable: true },
    { label: 'Unidades', fieldName: 'quantity', type: 'number', editable: true },
    { label: 'Tiempo de Entrega', fieldName: 'tiempoEntrega', editable: true },
    { label: 'Dirección', fieldName: 'direccion', type: 'text', editable: true },
    { label: 'Descuento (%)', fieldName: 'discount', type: 'number', editable: true, typeAttributes: { minimumFractionDigits: 2 } },
    { label: 'Factor', fieldName: 'factor', type: 'number', editable: true,
      typeAttributes: { minimumFractionDigits: 2 } },
    { label: 'Mensualidades', fieldName: 'mensualidad', type: 'number', editable: true },
    { label: 'Precio de renta total', fieldName: 'totalPrice', type: 'currency' },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [{ label: 'Eliminar', name: 'delete' }]
        }
    }
];

export default class TechQuoteLineItemsRentaList extends LightningElement {
    @api recordId;

    lineItems = [];
    draftValues = [];
    columns = COLUMNS;
    isLoading = false;
    showAgregarModal = false;
    showModificarModal = false;

    wiredResult;

    @wire(getQuoteLineItems, { quoteId: '$recordId' })
    wiredQli(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.lineItems = data;
        } else if (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        }
    }

    get hasData() {
        return this.lineItems && this.lineItems.length > 0;
    }

    get lineCount() {
        return this.lineItems ? this.lineItems.length : 0;
    }

    // ---------- Botones header ----------

    handleOpenAgregarRenta() {
        this.showAgregarModal = true;
    }

    handleOpenModificarRenta() {
        this.showModificarModal = true;
    }

    handleCloseModals() {
        this.showAgregarModal = false;
        this.showModificarModal = false;
    }

    async handleSaved() {
        this.handleCloseModals();
        await refreshApex(this.wiredResult);
        this.showToast('Éxito', 'Cambios guardados correctamente.', 'success');
    }

    // ---------- Edición inline ----------

    async handleInlineSave(event) {
        this.isLoading = true;
        const updatedFields = event.detail.draftValues;

        const payload = updatedFields.map((draft) => {
            const original = this.lineItems.find((li) => li.id === draft.id);
            const merged = { ...original, ...draft };
            return {
                id: merged.id,
                capturedPrice: parseFloat(merged.capturedPrice),
                quantity: parseFloat(merged.quantity),
                factor: parseFloat(merged.factor),
                mensualidad: merged.mensualidad ? parseFloat(merged.mensualidad) : null,
                discount: merged.discount ? parseFloat(merged.discount) : null,
                direccion: merged.direccion,
                tiempoEntrega: merged.tiempoEntrega
            };
        });

        try {
            await updateRentaLines({ linesJson: JSON.stringify(payload) });
            this.draftValues = [];
            await refreshApex(this.wiredResult);
            this.showToast('Éxito', 'Línea(s) actualizada(s).', 'success');
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // ---------- Acción de fila: eliminar ----------

    async handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (actionName === 'delete') {
            this.isLoading = true;
            try {
                await deleteRentaLine({ quoteLineItemId: row.id });
                await refreshApex(this.wiredResult);
                this.showToast('Éxito', 'Producto eliminado.', 'success');
            } catch (error) {
                this.showToast('Error', this.reduceError(error), 'error');
            } finally {
                this.isLoading = false;
            }
        }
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