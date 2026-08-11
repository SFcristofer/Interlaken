User fernanda = [SELECT Id, Name, Signature, Firma__c FROM User WHERE Name LIKE '%Fernanda%' AND IsActive = true LIMIT 1];

Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
email.setToAddresses(new String[] {'cristofer.contreras@technovalue.com.mx'});
email.setSubject('Prueba de Firmas - ' + fernanda.Name);

String htmlBody = '<h1>Prueba de Firmas</h1><p>Esta es una prueba de envío de correo para ver cómo llegan las firmas de <b>' + fernanda.Name + '</b>.</p>';

htmlBody += '<h2>Firma en campo estándar "Signature" (El que se envía actualmente)</h2>';
htmlBody += '<div style="border: 2px solid red; padding: 10px;">';
if (fernanda.Signature != null) {
    htmlBody += fernanda.Signature;
} else {
    htmlBody += '<i>Vacío (null)</i>';
}
htmlBody += '</div>';

htmlBody += '<h2>Firma en campo personalizado "Firma__c" (El de Texto Enriquecido)</h2>';
htmlBody += '<div style="border: 2px solid green; padding: 10px;">';
if (fernanda.Firma__c != null) {
    htmlBody += fernanda.Firma__c;
} else {
    htmlBody += '<i>Vacío (null)</i>';
}
htmlBody += '</div>';

email.setHtmlBody(htmlBody);
Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
System.debug('Email sent successfully!');
