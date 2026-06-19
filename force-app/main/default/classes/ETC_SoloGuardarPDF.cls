public with sharing class ETC_SoloGuardarPDF {

    @InvocableMethod(label='Save PDF Only' description='Guarda el PDF en Salesforce')
    public static void savePDF(List<InvocableRequest> requests) {

        // Mapa para almacenar los detalles de las cotizaciones
        Map<Id, Map<String, String>> quoteDetails = new Map<Id, Map<String, String>>();
        Set<Id> recordIds = new Set<Id>();

        // Recopilar todos los IDs de los registros
        for (InvocableRequest request : requests) {
            recordIds.add(request.recordId);
        }

        // Consultar los detalles de las cotizaciones
        for (Quote q : [SELECT Id, Opportunity.Name, Opportunity.RecordType.Name FROM Quote WHERE Id IN :recordIds]) {
            quoteDetails.put(q.Id, new Map<String, String>{
                'OpportunityName' => q.Opportunity.Name,
                'RecordTypeName' => q.Opportunity.RecordType.Name
            });
        }

        // Procesar cada solicitud
        for (InvocableRequest request : requests) {
            String recordId = request.recordId;
            String oppName = quoteDetails.containsKey(recordId) ? quoteDetails.get(recordId).get('OpportunityName') : 'Sin Nombre';
            String recordTypeName = quoteDetails.containsKey(recordId) ? quoteDetails.get(recordId).get('RecordTypeName') : 'Tipo Desconocido';

            // Determinar la página Visualforce a usar
            PageReference pdfPage;
            if (request.QuePDFesvariable == 'PDF_Coti1') {
                pdfPage = Page.PDF_Coti1;
            } else if (request.QuePDFesvariable == 'PDFUnico_Interlaken') {
                pdfPage = Page.PDFUnico_Interlaken;
            } else {
                throw new IllegalArgumentException('Nombre de página inválido: ' + request.QuePDFesvariable);
            }

            // Generar el PDF
            pdfPage.getParameters().put('id', recordId);
            Blob pdfBlob = (!Test.isRunningTest()) ? pdfPage.getContentAsPDF() : Blob.valueOf('Test');

            // Formatear la fecha en aa/MM/dd utilizando Datetime
            Datetime fechaHora = Datetime.now();
            String fechaFormateada = fechaHora.format('yyyy/MM/dd');

            // Crear el ContentVersion
            ContentVersion cv = new ContentVersion();
            cv.ContentLocation = 'S';
            cv.VersionData = pdfBlob;
            cv.FirstPublishLocationId = recordId;

            List<Quote> quoteList = [SELECT Name FROM Quote WHERE Id = :recordId LIMIT 1];

            String fileName = 'default.pdf'; 
            
            if (!quoteList.isEmpty()) {
                fileName = quoteList[0].Name + '.pdf'; 
            }
            System.debug('File Name: ' + fileName);
            
    
    
    
            

            cv.Title = fileName;
            cv.PathOnClient = fileName;

            try {
                insert cv;
            } catch (Exception e) {
                System.debug('Error al guardar PDF: ' + e.getMessage());
            }
        }
    }

    // Clase interna para definir la estructura de la solicitud
    public class InvocableRequest {
        @InvocableVariable
        public String recordId;

        @InvocableVariable
        public String QuePDFesvariable; // Nombre de la página Visualforce a usar
    }
}