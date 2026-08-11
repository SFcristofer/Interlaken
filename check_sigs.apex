for(User u : [SELECT Name, Signature, Firma__c FROM User WHERE Name = 'Rosario Camara' LIMIT 1]){
    System.debug('User: ' + u.Name);
    System.debug('Signature: ' + u.Signature);
    System.debug('Firma__c: ' + u.Firma__c);
}
