public without sharing class ETC_SendEmailWithOwnerSignature {
    
    public class EmailRequest {
        @InvocableVariable(required=true label='ID de la Plantilla de Correo (EmailTemplateId)')
        public Id templateId;
        
        @InvocableVariable(required=true label='ID del Contacto Destinatario (ContactId)')
        public Id contactId;
        
        @InvocableVariable(required=true label='ID de la Cotización (QuoteId)')
        public Id quoteId;
    }
    
    @InvocableMethod(label='Enviar Correo con Firma del Vendedor' description='Renderiza una plantilla y adjunta la firma personal del dueño de la cotización.')
    public static void sendEmails(List<EmailRequest> requests) {
        if(requests == null || requests.isEmpty()) return;
        
        // 1. Recolectar IDs de Cotizaciones
        Set<Id> quoteIds = new Set<Id>();
        for(EmailRequest req : requests) {
            if(req.quoteId != null) {
                quoteIds.add(req.quoteId);
            }
        }
        
        // 2. Consultar Cotizaciones para obtener el OwnerId
        Map<Id, Quote> quoteMap = new Map<Id, Quote>([SELECT Id, OwnerId FROM Quote WHERE Id IN :quoteIds]);
        
        // 3. Recolectar OwnerIds
        Set<Id> ownerIds = new Set<Id>();
        for(Quote q : quoteMap.values()) {
            if(q.OwnerId != null) {
                ownerIds.add(q.OwnerId);
            }
        }
        
        // 4. Consultar las firmas de los Usuarios (Vendedores)
        Map<Id, User> userMap = new Map<Id, User>([SELECT Id, Signature FROM User WHERE Id IN :ownerIds]);
        
        // 5. Consultar la dirección de correo general (OrgWideEmailAddress)
        Id owdId = null;
        OrgWideEmailAddress[] owds = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'info@interlakenmaq.com' LIMIT 1];
        if(!owds.isEmpty()) {
            owdId = owds[0].Id;
        }
        
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        
        // 6. Procesar cada solicitud
        for(EmailRequest req : requests) {
            if(req.templateId == null || req.contactId == null || req.quoteId == null) continue;
            
            Quote q = quoteMap.get(req.quoteId);
            if(q == null) continue;
            
            User owner = userMap.get(q.OwnerId);
            String signature = (owner != null && String.isNotBlank(owner.Signature)) ? owner.Signature : '';
            
            try {
                // Renderizar la plantilla nativamente
                Messaging.SingleEmailMessage renderResult = Messaging.renderStoredEmailTemplate(req.templateId, req.contactId, req.quoteId);
                
                String htmlBody = renderResult.getHtmlBody();
                String subject = renderResult.getSubject();
                
                // Si la firma no está vacía y tenemos cuerpo HTML, la inyectamos al final
                if(String.isNotBlank(signature) && String.isNotBlank(htmlBody)) {
                    if(htmlBody.containsIgnoreCase('</body>')) {
                        htmlBody = htmlBody.replaceFirst('(?i)</body>', '<br/><br/>' + signature + '</body>');
                    } else {
                        htmlBody += '<br/><br/>' + signature;
                    }
                }
                
                // Construir el correo
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setTargetObjectId(req.contactId);
                email.setWhatId(req.quoteId);
                email.setSaveAsActivity(true);
                email.setSubject(subject);
                email.setHtmlBody(htmlBody);
                
                if(owdId != null) {
                    email.setOrgWideEmailAddressId(owdId);
                }
                
                emailsToSend.add(email);
                
            } catch(Exception e) {
                System.debug('Error al renderizar o preparar el correo: ' + e.getMessage());
            }
        }
        
        // 7. Enviar todos los correos
        if(!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend, false);
        }
    }
}
