List<Product2> productsToActivate = [SELECT Id, IsActive FROM Product2 WHERE IsActive = false];
for(Product2 p : productsToActivate) {
    p.IsActive = true;
}
update productsToActivate;
