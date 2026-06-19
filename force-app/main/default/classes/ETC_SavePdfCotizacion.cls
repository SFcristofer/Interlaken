public with sharing class ETC_SavePdfCotizacion {
    public void attachPDF(String recordId,String QuePDFesvariable) {
        List<Quote> quoteList = [SELECT Opportunity.Name, Opportunity.RecordType.Name FROM Quote WHERE Id = :recordId LIMIT 1];

        String oppName = 'Sin Nombre';
        String recordTypeName = 'Tipo Desconocido';

        List<Quote> quoteName = [SELECT Name FROM Quote WHERE Id = :recordId LIMIT 1];

        String fileName = 'default.pdf'; 
        
        if (!quoteName.isEmpty()) {
            fileName = quoteName[0].Name + '.pdf'; 
        }
        System.debug('File Name: ' + fileName);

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
        cv.Title = fileName;
        cv.PathOnClient = cv.Title + '.' + 'pdf';

        try {
            insert cv;
            System.debug(cv);
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
        }
    }

    public void sendEmailWithPDF(String recordId,List<String> EmailList,List<Id> AttachmentIds, String PruebaTexto, String BccEmail,String QuePDFesvariable) {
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
        mail.setHtmlBody(PruebaTexto);
        mail.setFileAttachments(allAttachments);
        mail.setSubject('Cotización Solicitada - Montacargas y Equipos Marca HELI | INTERLAKEN MAQUINARIA');
        try {
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
            System.debug('Email sent to: EmailList');
        } catch (Exception e) {
            System.debug('Error sending email: ' + e.getMessage());
        }
    }

    @InvocableMethod(callout=true label='Save PDF and Send Email')
    public static void savePdfAndSendEmail(List<InvocableRequest> request) {
        ETC_SavePdfCotizacion savefile = new ETC_SavePdfCotizacion();
        savefile.attachPDF(request.get(0).recordId,request.get(0).QuePDFesvariable);
        savefile.sendEmailWithPDF(request.get(0).recordId, 
        request.get(0).EmailList,
        request.get(0).enviarDocumentos,
        request.get(0).PruebaTexto,
        request.get(0).BccEmail,
        request.get(0).QuePDFesvariable);
    }

    public class InvocableRequest {
        @InvocableVariable
        public String recordId;
        @InvocableVariable
        public List<String> EmailList;
        @InvocableVariable
        public List<Id> enviarDocumentos;
        @InvocableVariable
        public String PruebaTexto;
        @InvocableVariable
        public String BccEmail;
        @InvocableVariable
        public String QuePDFesvariable;
    }
}