import { LightningElement, wire, track } from 'lwc';
import getAccounts from '@salesforce/apex/AccountController.getAccounts';
import getTransactions from '@salesforce/apex/AccountController.getTransactions';
import createTransaction from '@salesforce/apex/AccountController.createTransaction';
import { refreshApex } from '@salesforce/apex';
import { subscribe, onError } from 'lightning/empApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class AccountDashboard extends LightningElement {

    // 🔷 Accounts
    @track accounts = [];
    wiredResult;

    // 🔷 Transactions
    @track transactions = [];
    wiredTxnResult;

    // 🔷 Form Fields
    selectedAccount;
    amount;
    type;

    subscription = null;

    @track isLoading = false;

    typeOptions = [
        { label: 'Credit', value: 'Credit' },
        { label: 'Debit', value: 'Debit' }
    ];

    // 🔹 Fetch Accounts
    @wire(getAccounts)
    wiredAccounts(result) {
        this.wiredResult = result;
        if (result.data) {
            this.accounts = result.data;
        } else if (result.error) {
            console.error('❌ Error fetching accounts:', result.error);
        }
    }

    // 🔹 Fetch Transactions (✅ FIXED with cssClass)
    @wire(getTransactions)
    wiredTransactions(result) {
        this.wiredTxnResult = result;

        if (result.data) {
            this.transactions = result.data.map(txn => {
                return {
                    ...txn,
                    cssClass: txn.Type__c === 'Credit' ? 'credit' : 'debit'
                };
            });
        } else if (result.error) {
            console.error('❌ Error fetching transactions:', result.error);
        }
    }

    // 🔹 Subscribe when component loads
    connectedCallback() {
        this.subscribeToEvent();
    }

    // 🔹 Platform Event Subscription
    subscribeToEvent() {
        const channelName = '/event/Transaction_Event__e';

        subscribe(channelName, -1, (event) => {
            console.log('✅ Event received:', event);

            // 🔥 Refresh BOTH (real-time sync)
            refreshApex(this.wiredResult);
            refreshApex(this.wiredTxnResult);
        })
        .then(response => {
            console.log('✅ Subscribed to channel:', response.channel);
            this.subscription = response;
        });

        onError(error => {
            console.error('❌ EMP API error:', error);
        });
    }

    // 🔹 Dropdown options
    get accountOptions() {
        return this.accounts.map(acc => ({
            label: acc.Name,
            value: acc.Id
        }));
    }

    // 🔹 Handlers
    handleAccountChange(event) {
        this.selectedAccount = event.detail.value;
    }

    handleAmountChange(event) {
        this.amount = event.detail.value;
    }

    handleTypeChange(event) {
        this.type = event.detail.value;
    }

    // 🔹 Create Transaction
    handleCreateTransaction() {

        if (!this.selectedAccount || !this.amount || !this.type) {
            this.showToast('Error', 'Please fill all fields', 'error');
            return;
        }

        this.isLoading = true;

        createTransaction({
            accountId: this.selectedAccount,
            amount: this.amount,
            type: this.type
        })
        .then(() => {
            console.log('✅ Transaction Created');

            this.showToast('Success', 'Transaction Created Successfully!', 'success');

            // 🔥 Refresh BOTH (backup safety)
            return Promise.all([
                refreshApex(this.wiredResult),
                refreshApex(this.wiredTxnResult)
            ]);
        })
        .catch(error => {
            console.error('❌ Error creating transaction:', error);

            this.showToast('Error', 'Transaction Failed', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

    // 🔹 Toast Helper
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}