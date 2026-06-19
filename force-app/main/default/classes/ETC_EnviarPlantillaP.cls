public with sharing class ETC_EnviarPlantillaP {

    public void attachPDF(String recordId,String QuePDFesvariable) {

        List<Quote> quoteList = [SELECT Opportunity.Name, Opportunity.RecordType.Name FROM Quote WHERE Id = :recordId LIMIT 1];

        String oppName = 'Sin Nombre';
        String recordTypeName = 'Tipo Desconocido';

        if (!quoteList.isEmpty()) {
            Quote quote = quoteList[0]; 
            oppName = quote.Opportunity.Name; 
            recordTypeName = quote.Opportunity.RecordType.Name;
            }

            PageReference pdfPage;
            if (QuePDFesvariable == 'PDF_Coti1') {
                pdfPage = Page.PDF_Coti1;
            } else if (QuePDFesvariable == 'PDFUnico_Interlaken') {
                pdfPage = Page.PDFUnico_Interlaken;
            } else {
                throw new IllegalArgumentException('Nombre de página inválido: ' + QuePDFesvariable);
            }
        pdfPage.getParameters().put('id', recordId);
        Blob pdfBlob = (!Test.isRunningTest()) ? pdfPage.getContentAsPDF() : blob.valueOf('Unit.Test');

        Datetime fechaHora = Datetime.now(); 
        String fechaFormateada = fechaHora.format('yy/MM/dd');
    

        ContentVersion cv = new ContentVersion(); 
        cv.ContentLocation = 'S';  
        cv.VersionData = pdfBlob;
        cv.FirstPublishLocationId = recordId;
        cv.Title = 'Cotización de ' + recordTypeName + ' Interlaken para ' + oppName + ' - ' + fechaFormateada;
        cv.PathOnClient = cv.Title + '.' + 'pdf';

        try {
            insert cv;
            System.debug(cv);
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
        }
    }

    public void sendEmailWithPDF(String recordId, String Plantilla,String Asunto, List<String> EmailList,List<Id> AttachmentIds,String QuePDFesvariable,String BccEmail) {
        List<Quote> quoteList = [SELECT Name FROM Quote WHERE Id = :recordId LIMIT 1];

        String fileName = 'default.pdf'; 
        
        if (!quoteList.isEmpty()) {
            fileName = quoteList[0].Name + '.pdf'; 
        }
        System.debug('File Name: ' + fileName);
        

        PageReference pdfPage;
        if (QuePDFesvariable == 'PDF_Coti1') {
            pdfPage = Page.PDF_Coti1;
        } else if (QuePDFesvariable == 'PDFUnico_Interlaken') {
            pdfPage = Page.PDFUnico_Interlaken;
        } else {
            throw new IllegalArgumentException('Nombre de página inválido: ' + QuePDFesvariable);
        }
        System.debug(QuePDFesvariable);
        pdfPage.getParameters().put('id', recordId);
        Blob pdfBlob = (!Test.isRunningTest()) ? pdfPage.getContentAsPDF() : blob.valueOf('Unit.Test');

        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(fileName);
        attachment.setBody(pdfBlob);
        attachment.setContentType('application/pdf');

        // Lista para todos los adjuntos
        List<Messaging.EmailFileAttachment> allAttachments = new List<Messaging.EmailFileAttachment>();
        allAttachments.add(attachment);

        // Procesar archivos adicionales desde AttachmentIds
        if (!AttachmentIds.isEmpty()) {
            List<ContentVersion> contentVersions = [
                SELECT Id, Title, VersionData, FileExtension 
                FROM ContentVersion 
                WHERE ContentDocumentId IN :AttachmentIds
            ];
            for (ContentVersion cv : contentVersions) {
                Messaging.EmailFileAttachment additionalAttachment = new Messaging.EmailFileAttachment();
                additionalAttachment.setFileName(cv.Title + '.' + cv.FileExtension);
                additionalAttachment.setBody(cv.VersionData);
                allAttachments.add(additionalAttachment);
            }
        }

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(EmailList);
        if (String.isNotBlank(BccEmail)) {
            mail.setBccAddresses(new List<String> { BccEmail }); // Un solo correo en CCO
        }    
        mail.setSubject(Asunto);
        mail.setHtmlBody(Plantilla);  
        mail.setFileAttachments(allAttachments);

        try {
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
            System.debug('Email sent to: EmailList');
        } catch (Exception e) {
            System.debug('Error sending email: ' + e.getMessage());
        }
    }

    @InvocableMethod(callout=true label='Save PDF and Send Email')
    public static void GuardarYEnviarPlantilla(List<InvocableRequest> request) {
        ETC_EnviarPlantillaP savefile = new ETC_EnviarPlantillaP();
        savefile.attachPDF(request.get(0).recordId, request.get(0).QuePDFesvariable);
        savefile.sendEmailWithPDF(request.get(0).recordId, 
        request.get(0).Plantilla, 
        request.get(0).Asunto, 
        request.get(0).EmailList,
        request.get(0).enviarDocumentos,
        request.get(0).QuePDFesvariable,
        request.get(0).BccEmail);  // Pasar plantilla
    }

    public class InvocableRequest {
        @InvocableVariable
        public String recordId;
        @InvocableVariable
        public String Plantilla;
        @InvocableVariable
        public String Asunto;
        @InvocableVariable
        public List<String> EmailList;
        @InvocableVariable
        public List<Id> enviarDocumentos;
        @InvocableVariable
        public String QuePDFesvariable;
        @InvocableVariable
        public String BccEmail;
    }
}