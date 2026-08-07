List<User> usersToUpdate = new List<User>();
for (User u : [SELECT Id, Name, Signature FROM User WHERE IsActive = true AND Signature != null]) {
    String sig = u.Signature;
    if (sig.contains('<img ')) {
        // Limpiamos inyecciones previas si existieran
        sig = sig.replace('width="500" ', '');
        sig = sig.replace('width="400" ', '');
        sig = sig.replace('width="350" ', '');
        sig = sig.replace('style="max-width: 500px;" ', '');
        sig = sig.replace('style="max-width: 400px;" ', '');
        sig = sig.replace('style="max-width: 350px;" ', '');
        
        // Inyectamos el nuevo tamaño
        sig = sig.replace('<img ', '<img width="350" style="max-width: 350px;" ');
        
        u.Signature = sig;
        usersToUpdate.add(u);
    }
}
if (!usersToUpdate.isEmpty()) {
    update usersToUpdate;
    System.debug('Actualizados ' + usersToUpdate.size() + ' usuarios.');
}
