Schema.DescribeFieldResult dfr = Quote.tech_Estado_de_seguimiento__c.getDescribe();
System.debug('Formula: ' + dfr.getCalculatedFormula());
System.debug('Type: ' + dfr.getType());
