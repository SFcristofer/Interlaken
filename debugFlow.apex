Savepoint sp = Database.setSavepoint();
List<Quote> quotes = [SELECT Id, Dias_Habiles_Transcurridos__c FROM Quote WHERE tech_Estado_de_seguimiento__c = 'Activo' LIMIT 1000];
for (Quote q : quotes) {
    if (q.Dias_Habiles_Transcurridos__c == null) {
        q.Dias_Habiles_Transcurridos__c = 0;
    }
    q.Dias_Habiles_Transcurridos__c += 1;
}
Database.SaveResult[] srList = Database.update(quotes, false);
Integer errorCount = 0;
for (Integer i = 0; i < srList.size(); i++) {
    if (!srList[i].isSuccess()) {
        errorCount++;
        for(Database.Error err : srList[i].getErrors()) {
            System.debug('ERROR_FOUND|' + quotes[i].Id + '|' + err.getMessage());
        }
    }
}
System.debug('TOTAL_ERRORS|' + errorCount);
Database.rollback(sp);
