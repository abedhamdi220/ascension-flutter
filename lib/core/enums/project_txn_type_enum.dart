
enum ProjectTxnTypeEnum {
  promote,
  purchase,
  sell,
  newCustomer;

  String get label => switch (this) {
    ProjectTxnTypeEnum.promote => 'Promote',
    ProjectTxnTypeEnum.purchase => 'Purchase',
    ProjectTxnTypeEnum.sell => 'Sell',
    ProjectTxnTypeEnum.newCustomer => 'New Customer',
  };

  bool get affectsMoney => this != ProjectTxnTypeEnum.newCustomer;

  bool get increasesBudget => this == ProjectTxnTypeEnum.sell;
}
