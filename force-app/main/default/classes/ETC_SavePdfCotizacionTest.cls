@IsTest
public with sharing class ETC_SavePdfCotizacionTest {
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
    static void testAttachPDF() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Ejecutar attachPDF
        Test.startTest();
        ETC_SavePdfCotizacion instance = new ETC_SavePdfCotizacion();
        instance.attachPDF(testQuote.Id, 'PDF_Coti1');
        Test.stopTest();

        // Verificar que el PDF se haya guardado en ContentVersion
        List<ContentVersion> savedPDFs = [SELECT Id FROM ContentVersion WHERE FirstPublishLocationId = :testQuote.Id];
        System.assertEquals(1, savedPDFs.size(), 'Debe existir un ContentVersion asociado a la cotización');
    }

    @isTest
    static void testSendEmailWithPDF() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Simular envío de correo
        Test.startTest();
        ETC_SavePdfCotizacion instance = new ETC_SavePdfCotizacion();
        instance.sendEmailWithPDF(
            testQuote.Id,
            new List<String>{'test@example.com'},
            new List<Id>(),
            '<html>Correo de prueba</html>',
            'bcc@example.com',
            'PDF_Coti1'
        );
        Test.stopTest();

        // No hay query para verificar emails enviados, pero se pueden revisar logs en debug
    }

    @isTest
    static void testSavePdfAndSendEmail() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Crear solicitud para savePdfAndSendEmail
        ETC_SavePdfCotizacion.InvocableRequest request = new ETC_SavePdfCotizacion.InvocableRequest();
        request.recordId = testQuote.Id;
        request.EmailList = new List<String>{'test@example.com'};
        request.enviarDocumentos = new List<Id>();
        request.PruebaTexto = '<html>Correo de prueba</html>';
        request.BccEmail = 'bcc@example.com';
        request.QuePDFesvariable = 'PDF_Coti1';

        Test.startTest();
        ETC_SavePdfCotizacion.savePdfAndSendEmail(new List<ETC_SavePdfCotizacion.InvocableRequest>{ request });
        Test.stopTest();

        // Verificar que el PDF se haya guardado
        List<ContentVersion> savedPDFs = [SELECT Id FROM ContentVersion WHERE FirstPublishLocationId = :testQuote.Id];
        System.assertEquals(1, savedPDFs.size(), 'Debe existir un ContentVersion después de ejecutar savePdfAndSendEmail');
    }

    @isTest
    static void testInvalidPDFType() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        Test.startTest();
        try {
            ETC_SavePdfCotizacion instance = new ETC_SavePdfCotizacion();
            instance.sendEmailWithPDF(
                testQuote.Id,
                new List<String>{'test@example.com'},
                new List<Id>(),
                '<html>Correo de prueba</html>',
                'bcc@example.com',
                'PDF_Invalido' // Tipo de PDF incorrecto
            );
            System.assert(false, 'Debe lanzar una excepción debido a un tipo de PDF inválido');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Nombre de página inválido'), 'Debe indicar que el nombre de la página es inválido');
        }
        Test.stopTest();
    }

}