User u = [SELECT Id, Signature FROM User WHERE Email = 'fcamara@interlakenmaq.com' OR SenderEmail = 'fcamara@interlakenmaq.com' LIMIT 1];

Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
mail.setToAddresses(new List<String>{'cristofer.contreras@technovalue.com.mx'});
mail.setSubject('Prueba de Firma Actualizada - InterLaken');
mail.setHtmlBody('Hola Cristofer,<br/><br/>Esta es una prueba enviada desde el sistema para verificar que el tamaño del GIF de la firma animada se ha reducido correctamente a 500 píxeles.<br/><br/>Saludos,<br/><br/>' + u.Signature);
mail.setUseSignature(false);

Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
System.debug('Email enviado con exito.');
