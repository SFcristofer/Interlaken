@IsTest
public with sharing class ETC_EviarPlantillaPTest {
    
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
        ETC_EnviarPlantillaP instance = new ETC_EnviarPlantillaP();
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
        ETC_EnviarPlantillaP instance = new ETC_EnviarPlantillaP();
        instance.sendEmailWithPDF(
            testQuote.Id,
            '<html>Prueba de plantilla</html>',
            'Asunto de prueba',
            new List<String>{'test@example.com'},
            new List<Id>(),
            'PDF_Coti1',
            'bcc@example.com'
        );
        Test.stopTest();

        // No hay query para verificar emails enviados, pero se pueden revisar logs en debug
    }

    @isTest
    static void testGuardarYEnviarPlantilla() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        // Crear solicitud para GuardarYEnviarPlantilla
        ETC_EnviarPlantillaP.InvocableRequest request = new ETC_EnviarPlantillaP.InvocableRequest();
        request.recordId = testQuote.Id;
        request.Plantilla = '<html>Correo de prueba</html>';
        request.Asunto = 'Asunto de prueba';
        request.EmailList = new List<String>{'test@example.com'};
        request.enviarDocumentos = new List<Id>();
        request.QuePDFesvariable = 'PDF_Coti1';
        request.BccEmail = 'bcc@example.com';

        Test.startTest();
        ETC_EnviarPlantillaP.GuardarYEnviarPlantilla(new List<ETC_EnviarPlantillaP.InvocableRequest>{ request });
        Test.stopTest();

        // Verificar que el PDF se haya guardado
        List<ContentVersion> savedPDFs = [SELECT Id FROM ContentVersion WHERE FirstPublishLocationId = :testQuote.Id];
        System.assertEquals(1, savedPDFs.size(), 'Debe existir un ContentVersion después de ejecutar GuardarYEnviarPlantilla');
    }

    @isTest
    static void testInvalidPDFType() {
        // Obtener la cotización creada en testSetup
        Quote testQuote = [SELECT Id FROM Quote LIMIT 1];

        Test.startTest();
        try {
            ETC_EnviarPlantillaP instance = new ETC_EnviarPlantillaP();
            instance.sendEmailWithPDF(
                testQuote.Id,
                '<html>Correo de prueba</html>',
                'Asunto de prueba',
                new List<String>{'test@example.com'},
                new List<Id>(),
                'PDF_Invalido', // Tipo de PDF incorrecto
                'bcc@example.com'
            );
            System.assert(false, 'Debe lanzar una excepción debido a un tipo de PDF inválido');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Nombre de página inválido'), 'Debe indicar que el nombre de la página es inválido');
        }
        Test.stopTest();
    }
}