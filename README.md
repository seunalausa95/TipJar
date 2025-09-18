 TipJar  Decentralized Tipping Protocol

TipJar is a decentralized tipping protocol built on Stacks that enables customers to tip salon stylists using STX tokens with automatic distribution capabilities.

 Features

 Salon Registration: Salon owners can register their businesses on the platform
 Stylist Management: Add stylists to salons with customizable tip distribution percentages
 Direct Tipping: Customers can tip individual stylists directly
 Automatic Distribution: Tips can be automatically distributed among multiple stylists
 Platform Fees: Configurable platform fees (default 2.5%, max 10%)
 Onchain Tracking: Complete transparency with all transactions recorded onchain

 Smart Contract Functions

 ReadOnly Functions
 getsalon(salonid)  Get salon information
 getstylist(stylistid)  Get stylist information  
 getsalontips(salonid)  Get total tips for a salon
 getstylisttips(stylistid)  Get total tips for a stylist
 getplatformfeerate()  Get current platform fee rate
 calculateplatformfee(amount)  Calculate platform fee for an amount

 Public Functions
 registersalon(name)  Register a new salon
 addstylist(salonid, stylistaddress, name, tippercentage)  Add a stylist to a salon
 tipstylist(salonid, stylistid, amount)  Tip an individual stylist
 tipsalon(salonid, amount, stylistids)  Distribute tip among multiple stylists
 setstyliststatus(salonid, stylistid, active)  Enable/disable a stylist
 setsalonstatus(salonid, active)  Enable/disable a salon
 setplatformfeerate(newrate)  Update platform fee rate (owner only)


🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

 Development Setup
1. Install Clarinet
2. Clone the repository
3. Run `clarinet check` to validate contracts
4. Submit pull requests with comprehensive tests

 📄 License

This project is licensed under the MIT License  see the (LICENSE) file for details.

 🛠️ Support

 Documentation
 [Stacks Documentation](https://docs.stacks.co/)
 [Clarity Language Reference](https://docs.stacks.co/clarity/)
