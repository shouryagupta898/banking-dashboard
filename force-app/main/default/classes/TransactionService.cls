public class TransactionService {

    public static void updateAccountBalance(Set<Id> accountIds) {

        if (accountIds == null || accountIds.isEmpty()) return;

        // 🔷 1. Get total CREDIT per account
        List<AggregateResult> creditResults = [
            SELECT Bank_Account__c accId, SUM(Amount__c) total
            FROM Transaction__c
            WHERE Bank_Account__c IN :accountIds
            AND Status__c = 'Success'
            AND Type__c = 'Credit'
            GROUP BY Bank_Account__c
        ];

        // 🔷 2. Get total DEBIT per account
        List<AggregateResult> debitResults = [
            SELECT Bank_Account__c accId, SUM(Amount__c) total
            FROM Transaction__c
            WHERE Bank_Account__c IN :accountIds
            AND Status__c = 'Success'
            AND Type__c = 'Debit'
            GROUP BY Bank_Account__c
        ];

        // 🔷 3. Prepare balance map
        Map<Id, Decimal> balanceMap = new Map<Id, Decimal>();

        // ➕ Add credits
        for (AggregateResult ar : creditResults) {
            balanceMap.put(
                (Id) ar.get('accId'),
                (Decimal) ar.get('total')
            );
        }

        // ➖ Subtract debits
        for (AggregateResult ar : debitResults) {
            Id accId = (Id) ar.get('accId');
            Decimal debit = (Decimal) ar.get('total');

            if (balanceMap.containsKey(accId)) {
                balanceMap.put(accId, balanceMap.get(accId) - debit);
            } else {
                balanceMap.put(accId, -debit);
            }
        }

        // 🔷 4. Fetch accounts
        List<Bank_Account__c> accountsToUpdate = [
            SELECT Id, Balance__c
            FROM Bank_Account__c
            WHERE Id IN :accountIds
        ];

        // 🔷 5. Update balances
        for (Bank_Account__c acc : accountsToUpdate) {
            acc.Balance__c = balanceMap.containsKey(acc.Id) 
                ? balanceMap.get(acc.Id) 
                : 0;
        }

        // 🔷 6. DML
        update accountsToUpdate;
    }
}