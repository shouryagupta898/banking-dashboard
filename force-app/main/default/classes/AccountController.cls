public with sharing class AccountController {

    // 🔷 Fetch Accounts
    @AuraEnabled(cacheable=true)
    public static List<Bank_Account__c> getAccounts() {
        return [
            SELECT Id, Name, Balance__c, Account_Type__c
            FROM Bank_Account__c
        ];
    }

    // 🔷 Create Transaction + Publish Event
    @AuraEnabled
    public static void createTransaction(Id accountId, Decimal amount, String type) {

        Transaction__c txn = new Transaction__c(
            Bank_Account__c = accountId,
            Amount__c = amount,
            Type__c = type,
            Status__c = 'Success'
        );

        insert txn;

        // 🔥 Platform Event Publish
        Transaction_Event__e eventMsg = new Transaction_Event__e(
            Account_Id__c = accountId,
            Amount__c = amount
        );

        EventBus.publish(new List<Transaction_Event__e>{ eventMsg });
    }

    // 🔷 NEW: Fetch Recent Transactions (FOR TABLE)
    @AuraEnabled(cacheable=true)
    public static List<Transaction__c> getTransactions() {
        return [
            SELECT Id, Name, Amount__c, Type__c, CreatedDate, Bank_Account__r.Name
            FROM Transaction__c
            ORDER BY CreatedDate DESC
            LIMIT 20
        ];
    }
}