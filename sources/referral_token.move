module referral_token::ReferralToken {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;

    /// Struct representing user's referral data
    struct ReferralData has store, key {
        total_rewards: u64,     // Total referral rewards earned
        referrer: address,      // Address of the user who referred this user
    }

    /// Struct representing the token system configuration
    struct TokenSystem has store, key {
        referral_rate: u64,     // Referral reward rate (percentage * 100, e.g., 500 = 5%)
        total_rewards_paid: u64, // Total rewards distributed
    }

    /// Initialize the referral token system
    public fun initialize_system(admin: &signer, referral_rate: u64) {
        let system = TokenSystem {
            referral_rate,
            total_rewards_paid: 0,
        };
        move_to(admin, system);
    }

    /// Register user with optional referrer and transfer tokens with referral rewards
    public fun transfer_with_referral(
        sender: &signer, 
        recipient: address, 
        amount: u64, 
        referrer: address,
        system_owner: address
    ) acquires ReferralData, TokenSystem {
        let sender_addr = signer::address_of(sender);
        
        // Register recipient if not already registered
        if (!exists<ReferralData>(recipient)) {
            let referral_data = ReferralData {
                total_rewards: 0,
                referrer: referrer,
            };
            move_to(sender, referral_data);
        };

        // Perform the main token transfer
        let transfer_amount = coin::withdraw<AptosCoin>(sender, amount);
        coin::deposit<AptosCoin>(recipient, transfer_amount);

        // Calculate and distribute referral reward
        let system = borrow_global_mut<TokenSystem>(system_owner);
        let reward = (amount * system.referral_rate) / 10000; // Convert percentage to actual amount
        
        if (reward > 0 && exists<ReferralData>(recipient)) {
            let recipient_data = borrow_global_mut<ReferralData>(recipient);
            let referrer_addr = recipient_data.referrer;
            
            // Pay referral reward to the referrer
            let reward_payment = coin::withdraw<AptosCoin>(sender, reward);
            coin::deposit<AptosCoin>(referrer_addr, reward_payment);
            
            // Update referrer's total rewards
            if (exists<ReferralData>(referrer_addr)) {
                let referrer_data = borrow_global_mut<ReferralData>(referrer_addr);
                referrer_data.total_rewards = referrer_data.total_rewards + reward;
            };
            
            // Update system stats
            system.total_rewards_paid = system.total_rewards_paid + reward;
        };
    }
}