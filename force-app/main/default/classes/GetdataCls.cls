public with sharing class GetdataCls {

    public Quote quote {get; set;}
    public Map<Id, String> consecutivoLetrasMap { get; set; }
    public List<String> condicionesGeneralesList { get; set; }
 
    
    
    public GetdataCls(ApexPages.StandardController controller) {

        Id recordId = System.currentPageReference().getParameters().get('id');
        
        quote = [SELECT Contact.Name,Contact.Email,ExpirationDate,Opportunity.Name,Owner.Name,Owner.Email,QuoteNumber,
        Contact.MobilePhone,Account.Name,Int_MostrarDescuento__c,Discount,GrandTotal,Mostrar_Totales__c,
        Ver_al_final__c,Int_Redondear__c,   Subtotal,Opportunity.RecordType.Name,
        Opportunity.CurrencyIsoCode,Condiciones_Generales__c,Account.Owner.MobilePhone,
        (SELECT Product2.Name,Product2.Imagen_del_producto__c,Discount,TECH_Factor__c,Product2.Capacidad_de_Carga_KG__c,Product2.Description,Descripci_n__c,Product2.Tiempo_de_Entrega__c, Quantity, UnitPrice, TotalPrice,Product2.Int_AlturaMastil__c,Product2.Int_MarcaMotorControlador__c,
        Product2.Int_OtraAlturaMastil__c,Int_PrecioUnitarioDescuento__c,Subtotal,Int_Tiempo_de_entrega__c,SortOrder,Int_Ajustar_altura__c,Int_Ajustar_capacidad_de_carga__c,Int_Ajustar_Nombre__c,Direccion__c,TECH_Mensualidad__c   FROM QuoteLineItems ORDER BY SortOrder),
        (SELECT Name,Cantidad__c,Precio_venta__c,Descripci_n__c,Descuento__c,Total__c,Subtotal__c,Imagen__c,Ink_TiempoEntrega__c,Int_CapacidadCarga_KG__c FROM Complementos_adicionales__r) FROM Quote where id =: recordId ];

        consecutivoLetrasMap = new Map<Id, String>();
        if (quote.Condiciones_Generales__c != null) {
            condicionesGeneralesList = quote.Condiciones_Generales__c.split('\n', 0);
        } else {
            condicionesGeneralesList = new List<String>();
        }

        for (Integer i = 0; i < quote.QuoteLineItems.size(); i++) {
            consecutivoLetrasMap.put(quote.QuoteLineItems[i].Id, String.fromCharArray(new List<Integer>{65 + i}));
        }
    }

   
   

}