# POS Feature

This feature owns the in-app POS catalog, local cart persistence, checkout draft state, and checkout orchestration.

## Main Files

- Page shell: [pos_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/pages/pos_page.dart)
- Cart page: [pos_cart_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/pages/pos_cart_page.dart)
- Catalog controller: [pos_catalog_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/controllers/pos_catalog_controller.dart)
- Cart controller: [pos_cart_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/controllers/pos_cart_controller.dart)
- Checkout draft controller: [pos_checkout_draft_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/controllers/pos_checkout_draft_controller.dart)
- Checkout flow controller: [pos_checkout_flow_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/presentation/controllers/pos_checkout_flow_controller.dart)
- Local persistence: [pos_local_ds.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/data/datasources/pos_local_ds.dart)
- Data models: [pos_cart_models.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/domain/entities/pos_cart_models.dart)

## Responsibilities

- load POS catalog with POS profile context
- persist cart lines locally
- persist checkout/customer/payment draft locally
- validate and submit POS checkout through Sales Invoice APIs
- keep retryable submit state when submit fails

## Checkout Flow

1. user adds item to cart
2. cart line is saved locally
3. checkout draft is saved locally
4. `PosCheckoutFlowController` loads POS profile context
5. stock is validated
6. invoice is created
7. invoice is submitted
8. success clears local cart and draft
9. submit failure keeps retryable state

## Maintenance Rules

- UI widgets should stay thin
- cart persistence belongs in the local datasource/controller layer
- create/submit orchestration belongs in `PosCheckoutFlowController`
- reuse shared app feedback for retry/success/error messages
- keep POS-specific catalog logic separate from generic Items feature logic
