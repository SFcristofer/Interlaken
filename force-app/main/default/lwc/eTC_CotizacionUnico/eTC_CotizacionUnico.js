import { LightningElement, api, track } from "lwc";
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from "lightning/flowSupport";

export default class ETC_CotizacionUnico extends LightningElement {

    @api recordId = ""; // Record ID del registro actual
    @api selectedAction = ""; // Variable de salida hacia el flujo
    @track srcPdf = "";

    connectedCallback() {
        this.srcPdf = `/apex/PDFUnico_Interlaken?Id=${this.recordId}`;
    }
}