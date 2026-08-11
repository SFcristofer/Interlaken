/**
 * TECHQuoteLineItemRentaController
 * Controlador para el LWC quoteLineItemsRentaList y los modales
 * "Agregar productos renta" / "Modificar productos renta".
 */
public with sharing class TECHQuoteLineItemRentaController {

    /**
     * Contexto de la Quote: RecordType de la Opportunity y Pricebook asignado.
     */
    public class QuoteContext {
        @AuraEnabled public Id pricebook2Id;
        @AuraEnabled public String oppRecordType; // DeveloperName: 'Renta' o 'Venta'
    }

    /**
     * Wrapper liviano para enviar/recibir datos de QLI hacia el LWC.
     */
    public class QliWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public Id productId;
        @AuraEnabled public Id pricebookEntryId;
        @AuraEnabled public String productName;
        @AuraEnabled public String productCode;
        @AuraEnabled public Decimal listPrice;
        @AuraEnabled public Decimal capturedPrice;
        @AuraEnabled public Decimal unitPrice;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal factor;
        @AuraEnabled public Decimal discount;
        @AuraEnabled public Decimal totalPrice;
        @AuraEnabled public String tiempoEntrega;
        @AuraEnabled public String direccion;
        @AuraEnabled public Decimal mensualidad;
    }

    /**
     * Wrapper para Pricebooks activos.
     */
    public class PricebookOption {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
    }

    /**
     * Devuelve el contexto de la Quote: RecordType de la Opp y Pricebook asignado.
     */
    @AuraEnabled(cacheable=true)
    public static QuoteContext getQuoteContext(Id quoteId) {
        Quote q = [
            SELECT Pricebook2Id, Opportunity.RecordType.DeveloperName
            FROM Quote
            WHERE Id = :quoteId
            LIMIT 1
        ];
        QuoteContext ctx = new QuoteContext();
        ctx.pricebook2Id = q.Pricebook2Id;
        ctx.oppRecordType = q.Opportunity.RecordType.DeveloperName;
        return ctx;
    }

    /**
     * Devuelve los Pricebooks activos (excluyendo Standard Price Book).
     */
    @AuraEnabled(cacheable=true)
    public static List<PricebookOption> getActivePricebooks() {
        List<PricebookOption> result = new List<PricebookOption>();
        for (Pricebook2 pb : [
            SELECT Id, Name
            FROM Pricebook2
            WHERE IsActive = true AND IsStandard = false
            ORDER BY Name ASC
        ]) {
            PricebookOption opt = new PricebookOption();
            opt.id = pb.Id;
            opt.name = pb.Name;
            result.add(opt);
        }
        return result;
    }

    /**
     * Asigna un Pricebook a la Quote.
     */
    @AuraEnabled
    public static void assignPricebook(Id quoteId, Id pricebookId) {
        update new Quote(Id = quoteId, Pricebook2Id = pricebookId);
    }

    /**
     * Devuelve los QuoteLineItems de la Quote para la tabla custom.
     */
    @AuraEnabled(cacheable=true)
    public static List<QliWrapper> getQuoteLineItems(Id quoteId) {
        List<QliWrapper> result = new List<QliWrapper>();

        for (QuoteLineItem qli : [
            SELECT Id, Product2Id, PricebookEntryId, Quantity,
                   ListPrice, UnitPrice, Discount, TECH_Factor__c, TotalPrice,
                   Tiempo_de_Entrega__c, Int_Tiempo_de_entrega__c, Direccion__c, TECH_Mensualidad__c,
                   Product2.Name, Product2.ProductCode
            FROM QuoteLineItem
            WHERE QuoteId = :quoteId
            ORDER BY SortOrder ASC, CreatedDate ASC
        ]) {
            QliWrapper w = new QliWrapper();
            w.id = qli.Id;
            w.productId = qli.Product2Id;
            w.pricebookEntryId = qli.PricebookEntryId;
            w.productName = qli.Product2.Name;
            w.productCode = qli.Product2.ProductCode;
            w.listPrice = qli.ListPrice;
            w.unitPrice = qli.UnitPrice;
            w.quantity = qli.Quantity;
            w.factor = qli.TECH_Factor__c;
            w.discount = qli.Discount;
            w.totalPrice = qli.TotalPrice;
            w.tiempoEntrega = String.isNotBlank(qli.Int_Tiempo_de_entrega__c) ? qli.Int_Tiempo_de_entrega__c : qli.Tiempo_de_Entrega__c;
            w.direccion = qli.Direccion__c;
            w.mensualidad = qli.TECH_Mensualidad__c;
            w.capturedPrice = (qli.TECH_Factor__c != null && qli.UnitPrice != null)
                ? qli.UnitPrice * qli.TECH_Factor__c
                : qli.UnitPrice;
            result.add(w);
        }
        return result;
    }

    /**
     * Busca PricebookEntries activos del Pricebook asignado a la Quote,
     * filtrando por nombre o código de producto.
     */
    @AuraEnabled(cacheable=true)
    public static List<QliWrapper> searchPricebookEntries(Id quoteId, String searchTerm) {
        Quote q = [SELECT Id, Pricebook2Id FROM Quote WHERE Id = :quoteId LIMIT 1];

        if (q.Pricebook2Id == null) {
            throw new AuraHandledException('La cotización no tiene un Pricebook asignado.');
        }

        String term = '%' + String.escapeSingleQuotes(searchTerm) + '%';

        List<QliWrapper> result = new List<QliWrapper>();
        for (PricebookEntry pbe : [
            SELECT Id, Product2Id, UnitPrice,
                   Product2.Name, Product2.ProductCode,
                   Product2.Tiempo_de_Entrega__c
            FROM PricebookEntry
            WHERE Pricebook2Id = :q.Pricebook2Id
              AND IsActive = true
              AND (Product2.Name LIKE :term OR Product2.ProductCode LIKE :term)
            ORDER BY Product2.Name ASC
            LIMIT 50
        ]) {
            QliWrapper w = new QliWrapper();
            w.pricebookEntryId = pbe.Id;
            w.productId = pbe.Product2Id;
            w.productName = pbe.Product2.Name;
            w.productCode = pbe.Product2.ProductCode;
            w.listPrice = pbe.UnitPrice;
            w.capturedPrice = pbe.UnitPrice;
            w.tiempoEntrega = pbe.Product2.Tiempo_de_Entrega__c;
            result.add(w);
        }
        return result;
    }

    /**
     * Inserta nuevos QuoteLineItems desde el modal "Agregar productos renta".
     * Recibe JSON string para evitar problemas de serialización del framework Lightning.
     * UnitPrice persistido = capturedPrice / TECH_Factor__c (validado > 0).
     * TotalPrice = UnitPrice * Quantity, calculado nativamente por Salesforce.
     */
    @AuraEnabled
    public static void insertRentaLines(Id quoteId, String linesJson) {
        List<QliWrapper> lines = (List<QliWrapper>) JSON.deserialize(linesJson, List<QliWrapper>.class);
        List<QuoteLineItem> toInsert = new List<QuoteLineItem>();

        for (QliWrapper w : lines) {
            validateFactor(w.factor);

            QuoteLineItem qli = new QuoteLineItem();
            qli.QuoteId = quoteId;
            qli.PricebookEntryId = w.pricebookEntryId;
            qli.Product2Id = w.productId;
            qli.Quantity = w.quantity;
            qli.UnitPrice = w.capturedPrice / w.factor;
            qli.TECH_Factor__c = w.factor;
            qli.Discount = w.discount;
            qli.Direccion__c = w.direccion;
            qli.Int_Tiempo_de_entrega__c = w.tiempoEntrega;
            qli.TECH_Mensualidad__c = w.mensualidad;
            toInsert.add(qli);
        }

        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
    }

    /**
     * Actualiza QuoteLineItems existentes (edición inline o modal masivo).
     * Recibe JSON string para evitar problemas de serialización del framework Lightning.
     * UnitPrice persistido = capturedPrice / TECH_Factor__c.
     * TotalPrice = UnitPrice * Quantity, recalculado nativamente por Salesforce.
     */
    @AuraEnabled
    public static void updateRentaLines(String linesJson) {
        List<QliWrapper> lines = (List<QliWrapper>) JSON.deserialize(linesJson, List<QliWrapper>.class);
        List<QuoteLineItem> toUpdate = new List<QuoteLineItem>();

        for (QliWrapper w : lines) {
            validateFactor(w.factor);

            QuoteLineItem qli = new QuoteLineItem(
                Id = w.id,
                Quantity = w.quantity,
                UnitPrice = w.capturedPrice / w.factor,
                TECH_Factor__c = w.factor,
                Discount = w.discount,
                Direccion__c = w.direccion,
                Int_Tiempo_de_entrega__c = w.tiempoEntrega,
                TECH_Mensualidad__c = w.mensualidad
            );
            toUpdate.add(qli);
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    /**
     * Elimina un QuoteLineItem (acción de fila en la tabla custom).
     */
    @AuraEnabled
    public static void deleteRentaLine(Id quoteLineItemId) {
        delete new QuoteLineItem(Id = quoteLineItemId);
    }

    private static void validateFactor(Decimal factor) {
        if (factor == null || factor == 0) {
            throw new AuraHandledException('El Factor debe ser mayor a 0.');
        }
    }
}