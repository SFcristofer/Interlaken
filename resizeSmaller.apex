User u = [SELECT Id, Signature FROM User WHERE Email = 'fcamara@interlakenmaq.com' OR SenderEmail = 'fcamara@interlakenmaq.com' LIMIT 1];
if (u.Signature != null && u.Signature.contains('width="500"')) {
    u.Signature = u.Signature.replace('width="500"', 'width="350"').replace('max-width: 500px;', 'max-width: 350px;');
    update u;
}

Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
mail.setToAddresses(new List<String>{'cristofer.contreras@technovalue.com.mx'});
mail.setSubject('Prueba 2 de Firma Actualizada (Más pequeña) - InterLaken');
mail.setHtmlBody('Hola Cristofer,<br/><br/>Esta es la segunda prueba. He reducido el tamaño del GIF de la firma a 350 píxeles.<br/><br/>Saludos,<br/><br/>' + u.Signature);
mail.setUseSignature(false);
Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
