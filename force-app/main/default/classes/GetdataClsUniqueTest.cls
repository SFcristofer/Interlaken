@IsTest
public with sharing class GetdataClsUniqueTest {
    @TestSetup
    private static void makeData(){
        Opportunity newOpportunity = new Opportunity(Name='Test Opportunity', CloseDate=System.today(), StageName='Prospecting', Amount=100000);
        insert newOpportunity;
        insert new Quote(Name='Test Quote', OpportunityId=newOpportunity.Id);
    }
    
    @IsTest
    private static void  testController() {
        Quote quote = [SELECT Id FROM Quote LIMIT 1];
        
        // Indicar la pagina
        PageReference pdf = Page.PDF_Coti1;
        pdf.getParameters().put('id', String.valueOf(quote.Id));
        Test.setCurrentPage(pdf);

        // Instancia del controlador estandar
        ApexPages.StandardController sc = new ApexPages.StandardController(quote);
        GetdataClsUnique controller = new GetdataClsUnique(sc);
    }
}