@IsTest
public with sharing class ETC_SoloGuardarPDFTest {
    @testSetup
    static void setupTestData() {
        // Crear una oportunidad de prueba
        Opportunity opp = new Opportunity(
            Name = 'Oportunidad de Prueba',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        // Crear una cotización de prueba asociada a la oportunidad
        Quote quote = new Quote(
            Name = 'Cotización de Prueba',
            OpportunityId = opp.Id
        );
        insert quote;
    }

    @isTest
    static void testSavePDF_Success() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Crear una solicitud de invocable con un tipo de PDF válido
        ETC_SoloGuardarPDF.InvocableRequest request = new ETC_SoloGuardarPDF.InvocableRequest();
        request.recordId = testQuote.Id;
        request.QuePDFesvariable = 'PDF_Coti1'; // Simulando un PDF válido

        Test.startTest();
        ETC_SoloGuardarPDF.savePDF(new List<ETC_SoloGuardarPDF.InvocableRequest>{ request });
        Test.stopTest();

        // Verificar que el PDF se haya guardado correctamente en ContentVersion
        List<ContentVersion> savedPDFs = [SELECT Id, Title FROM ContentVersion WHERE FirstPublishLocationId = :testQuote.Id];
        System.assertEquals(1, savedPDFs.size(), 'Debe existir un ContentVersion asociado a la cotización');
        System.assert(savedPDFs[0].Title.contains('Cotización'), 'El título del PDF debe contener "Cotización"');
    }

    @isTest
    static void testSavePDF_InvalidPDFType() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Crear una solicitud con un PDF no válido
        ETC_SoloGuardarPDF.InvocableRequest request = new ETC_SoloGuardarPDF.InvocableRequest();
        request.recordId = testQuote.Id;
        request.QuePDFesvariable = 'PDF_Invalido'; // Nombre incorrecto

        Test.startTest();
        try {
            ETC_SoloGuardarPDF.savePDF(new List<ETC_SoloGuardarPDF.InvocableRequest>{ request });
            System.assert(false, 'Debe lanzar una excepción debido a un tipo de PDF inválido');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Nombre de página inválido'), 'Debe indicar que el nombre de la página es inválido');
        }
        Test.stopTest();
    }

    @isTest
    static void testSavePDF_MultipleRecords() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Crear dos solicitudes de invocable con diferentes tipos de PDF
        ETC_SoloGuardarPDF.InvocableRequest request1 = new ETC_SoloGuardarPDF.InvocableRequest();
        request1.recordId = testQuote.Id;
        request1.QuePDFesvariable = 'PDF_Coti1';

        ETC_SoloGuardarPDF.InvocableRequest request2 = new ETC_SoloGuardarPDF.InvocableRequest();
        request2.recordId = testQuote.Id;
        request2.QuePDFesvariable = 'PDFUnico_Interlaken';

        Test.startTest();
        ETC_SoloGuardarPDF.savePDF(new List<ETC_SoloGuardarPDF.InvocableRequest>{ request1, request2 });
        Test.stopTest();

        // Verificar que se crearon dos ContentVersion
        List<ContentVersion> savedPDFs = [SELECT Id FROM ContentVersion WHERE FirstPublishLocationId = :testQuote.Id];
        System.assertEquals(2, savedPDFs.size(), 'Debe haber dos ContentVersion creados');
    }
}