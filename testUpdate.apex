Quote q = [SELECT Id, Dias_Habiles_Transcurridos__c FROM Quote WHERE Id = '0Q0Uf00000MEhObKAL'];
q.Dias_Habiles_Transcurridos__c = 4;
try {
    update q;
    System.debug('Success');
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
}
