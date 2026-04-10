trigger TransactionTrigger on Transaction__c (after insert, after update, after delete, after undelete) {
    
    if (Trigger.isAfter) {
        
        Set<Id> accountIds = new Set<Id>();

        if (Trigger.isInsert || Trigger.isUpdate || Trigger.isUndelete) {
            for (Transaction__c txn : Trigger.new) {
                if (txn.Bank_Account__c != null) {
                    accountIds.add(txn.Bank_Account__c);
                }
            }
        }

        if (Trigger.isDelete) {
            for (Transaction__c txn : Trigger.old) {
                if (txn.Bank_Account__c != null) {
                    accountIds.add(txn.Bank_Account__c);
                }
            }
        }

        if (!accountIds.isEmpty()) {
            TransactionService.updateAccountBalance(accountIds);
        }
    }
}