@isTest
private class TECHQuoteLineItemRentaControllerTest {

    @testSetup
    static void setup() {
        Product2 prod = new Product2(Name = 'Test Prod', IsActive = true, ProductCode = 'TEST-001', Tiempo_de_Entrega__c = '3 dias');
        insert prod;
        
        Id stdPricebookId = Test.getStandardPricebookId();
        PricebookEntry pbeStd = new PricebookEntry(Pricebook2Id = stdPricebookId, Product2Id = prod.Id, UnitPrice = 100, IsActive = true);
        insert pbeStd;
        
        Pricebook2 customPB = new Pricebook2(Name = 'Custom PB', IsActive = true);
        insert customPB;
        
        PricebookEntry pbeCustom = new PricebookEntry(Pricebook2Id = customPB.Id, Product2Id = prod.Id, UnitPrice = 120, IsActive = true);
        insert pbeCustom;
        
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Opportunity opp = new Opportunity(Name = 'Test Opp', StageName = 'Prospecting', CloseDate = Date.today(), AccountId = acc.Id);
        insert opp;
        
        Quote q = new Quote(Name = 'Test Quote', OpportunityId = opp.Id, Pricebook2Id = customPB.Id);
        insert q;
        
        QuoteLineItem qli = new QuoteLineItem(
            QuoteId = q.Id, 
            PricebookEntryId = pbeCustom.Id, 
            Quantity = 1, 
            UnitPrice = 100, 
            Product2Id = prod.Id,
            TECH_Factor__c = 1.0
        );
        insert qli;
    }

    @isTest
    static void testGetQuoteContext() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        TECHQuoteLineItemRentaController.QuoteContext ctx = TECHQuoteLineItemRentaController.getQuoteContext(q.Id);
        System.assertNotEquals(null, ctx.pricebook2Id);
    }
    
    @isTest
    static void testGetActivePricebooks() {
        List<TECHQuoteLineItemRentaController.PricebookOption> pbs = TECHQuoteLineItemRentaController.getActivePricebooks();
        System.assert(pbs.size() > 0);
    }
    
    @isTest
    static void testAssignPricebook() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        Pricebook2 customPB = [SELECT Id FROM Pricebook2 WHERE Name = 'Custom PB' LIMIT 1];
        TECHQuoteLineItemRentaController.assignPricebook(q.Id, customPB.Id);
        
        Quote updatedQ = [SELECT Pricebook2Id FROM Quote WHERE Id = :q.Id];
        System.assertEquals(customPB.Id, updatedQ.Pricebook2Id);
    }
    
    @isTest
    static void testGetQuoteLineItems() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        List<TECHQuoteLineItemRentaController.QliWrapper> qlis = TECHQuoteLineItemRentaController.getQuoteLineItems(q.Id);
        System.assert(qlis.size() > 0);
    }
    
    @isTest
    static void testSearchPricebookEntries() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        List<TECHQuoteLineItemRentaController.QliWrapper> results = TECHQuoteLineItemRentaController.searchPricebookEntries(q.Id, 'Test');
        System.assert(results.size() > 0);
    }
    
    @isTest
    static void testInsertRentaLines() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        PricebookEntry pbe = [SELECT Id, Product2Id FROM PricebookEntry WHERE Pricebook2.Name = 'Custom PB' LIMIT 1];
        
        TECHQuoteLineItemRentaController.QliWrapper w = new TECHQuoteLineItemRentaController.QliWrapper();
        w.pricebookEntryId = pbe.Id;
        w.productId = pbe.Product2Id;
        w.quantity = 2;
        w.capturedPrice = 200;
        w.factor = 1.5;
        w.discount = 10;
        w.tiempoEntrega = '5 dias';
        w.direccion = 'Test Dir';
        
        List<TECHQuoteLineItemRentaController.QliWrapper> lines = new List<TECHQuoteLineItemRentaController.QliWrapper>{ w };
        
        Test.startTest();
        TECHQuoteLineItemRentaController.insertRentaLines(q.Id, JSON.serialize(lines));
        Test.stopTest();
        
        List<QuoteLineItem> qlis = [SELECT Id, Int_Tiempo_de_entrega__c FROM QuoteLineItem WHERE Quantity = 2];
        System.assertEquals(1, qlis.size());
        System.assertEquals('5 dias', qlis[0].Int_Tiempo_de_entrega__c);
    }
    
    @isTest
    static void testUpdateRentaLines() {
        QuoteLineItem qli = [SELECT Id, QuoteId FROM QuoteLineItem LIMIT 1];
        
        TECHQuoteLineItemRentaController.QliWrapper w = new TECHQuoteLineItemRentaController.QliWrapper();
        w.id = qli.Id;
        w.quantity = 3;
        w.capturedPrice = 300;
        w.factor = 2.0;
        w.tiempoEntrega = '7 dias';
        
        List<TECHQuoteLineItemRentaController.QliWrapper> lines = new List<TECHQuoteLineItemRentaController.QliWrapper>{ w };
        
        Test.startTest();
        TECHQuoteLineItemRentaController.updateRentaLines(JSON.serialize(lines));
        Test.stopTest();
        
        QuoteLineItem updatedQli = [SELECT Id, Int_Tiempo_de_entrega__c FROM QuoteLineItem WHERE Id = :qli.Id];
        System.assertEquals('7 dias', updatedQli.Int_Tiempo_de_entrega__c);
    }
    
    @isTest
    static void testDeleteRentaLine() {
        QuoteLineItem qli = [SELECT Id FROM QuoteLineItem LIMIT 1];
        Test.startTest();
        TECHQuoteLineItemRentaController.deleteRentaLine(qli.Id);
        Test.stopTest();
        
        List<QuoteLineItem> qlis = [SELECT Id FROM QuoteLineItem];
        System.assertEquals(0, qlis.size());
    }
    
    @isTest
    static void testValidateFactorError() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        TECHQuoteLineItemRentaController.QliWrapper w = new TECHQuoteLineItemRentaController.QliWrapper();
        w.factor = 0; // Invalid
        List<TECHQuoteLineItemRentaController.QliWrapper> lines = new List<TECHQuoteLineItemRentaController.QliWrapper>{ w };
        
        Boolean hasError = false;
        try {
            TECHQuoteLineItemRentaController.insertRentaLines(q.Id, JSON.serialize(lines));
        } catch (Exception e) {
            hasError = true;
        }
        System.assert(hasError);
    }
}
