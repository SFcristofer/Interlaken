User u = [SELECT Id, Signature FROM User WHERE Email = 'fcamara@interlakenmaq.com' OR SenderEmail = 'fcamara@interlakenmaq.com' LIMIT 1];
if (u.Signature != null && u.Signature.contains('<img ')) {
    if (!u.Signature.contains('width=')) {
        u.Signature = u.Signature.replace('<img ', '<img width="500" style="max-width: 500px;" ');
        update u;
        System.debug('Firma actualizada con exito: ' + u.Signature);
    } else {
        System.debug('La firma ya tenia limites de tamaño.');
    }
}
