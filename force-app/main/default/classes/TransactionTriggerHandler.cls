public class TransactionTriggerHandler {
    
    public static void handleAfter(List<Transaction__c> newList) {
        
        Set<Id> accountIds = new Set<Id>();
        
        for (Transaction__c txn : newList) {
            if (txn.Bank_Account__c != null) {
                accountIds.add(txn.Bank_Account__c);
            }
        }

        TransactionService.updateAccountBalance(accountIds);
    }
}