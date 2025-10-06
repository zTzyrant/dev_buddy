# DevBuddy Cashflow - Data Format Documentation

This document describes the data format used by DevBuddy Cashflow for exporting and importing transaction data.

## JSON Structure

```json
{
  "version": "1.0",
  "exportDate": "2024-01-15T14:30:00.000Z",
  "app": "DevBuddy Cashflow",
  "data": {
    "transactions": [...],
    "recentNotes": [...]
  },
  "summary": {...}
}
```

## Field Descriptions

### Root Level

- **version**: String - Data format version (currently "1.0")
- **exportDate**: String - ISO 8601 timestamp when data was exported
- **app**: String - Application name
- **data**: Object - Contains the actual user data
- **summary**: Object - Financial summary at time of export

### Transaction Object

Each transaction in the `transactions` array has the following structure:

```json
{
  "id": "uuid-string",
  "type": "income" | "expense",
  "amount": 15000.0,
  "note": "buying mcd",
  "description": "Large meal with extra cheese",
  "date": "2024-01-15T12:00:00.000Z"
}
```

#### Transaction Fields

- **id**: String - Unique identifier for the transaction (UUID format)
- **type**: String - Either "income" or "expense"
- **amount**: Number - Transaction amount in Rupiah (decimal)
- **note**: String - Transaction note/category
- **description**: String - Optional detailed description (may be empty string)
- **date**: String - ISO 8601 timestamp of the transaction

### Recent Notes Array

Array of strings containing recently used transaction notes:

```json
"recentNotes": [
  "buying mcd",
  "lunch",
  "dinner",
  "transportation",
  "shopping",
  "groceries",
  "fuel"
]
```

### Summary Object

Financial summary at export time:

```json
"summary": {
  "income": 5000000.0,
  "expenses": 3250000.0,
  "balance": 1750000.0
}
```

#### Summary Fields

- **income**: Number - Total income amount
- **expenses**: Number - Total expenses amount
- **balance**: Number - Net balance (income - expenses)

## Example Complete Data

```json
{
  "version": "1.0",
  "exportDate": "2024-01-15T14:30:00.000Z",
  "app": "DevBuddy Cashflow",
  "data": {
    "transactions": [
      {
        "id": "123e4567-e89b-12d3-a456-426614174000",
        "type": "expense",
        "amount": 45000.0,
        "note": "buying mcd",
        "description": "Large Big Mac meal with coke",
        "date": "2024-01-15T12:00:00.000Z"
      },
      {
        "id": "123e4567-e89b-12d3-a456-426614174001",
        "type": "expense",
        "amount": 15000.0,
        "note": "lunch",
        "description": "Nasi goreng with ayam bakar",
        "date": "2024-01-14T13:00:00.000Z"
      },
      {
        "id": "123e4567-e89b-12d3-a456-426614174002",
        "type": "income",
        "amount": 5000000.0,
        "note": "salary",
        "description": "Monthly salary January 2024",
        "date": "2024-01-01T09:00:00.000Z"
      },
      {
        "id": "123e4567-e89b-12d3-a456-426614174003",
        "type": "expense",
        "amount": 50000.0,
        "note": "transportation",
        "description": "Monthly transport card top-up",
        "date": "2024-01-10T08:00:00.000Z"
      },
      {
        "id": "123e4567-e89b-12d3-a456-426614174004",
        "type": "expense",
        "amount": 350000.0,
        "note": "shopping",
        "description": "New shoes and clothes at mall",
        "date": "2024-01-13T16:00:00.000Z"
      }
    ],
    "recentNotes": [
      "buying mcd",
      "lunch",
      "dinner",
      "transportation",
      "shopping",
      "salary",
      "groceries",
      "fuel"
    ]
  },
  "summary": {
    "income": 5000000.0,
    "expenses": 510000.0,
    "balance": 4490000.0
  }
}
```

## File Naming Convention

Exported files follow this naming pattern:
```
cashflow_backup_YYYYMMDD_HHMMSS.json
```

Example:
```
cashflow_backup_20240115_143000.json
```

## Import/Export Features

### Export Features
- All transactions are exported in chronological order
- Recent notes are preserved
- Financial summary is calculated at export time
- Files are saved in JSON format with proper indentation
- Files are stored in the app's documents directory

### Import Features
- Data validation before import
- Preserves existing data (append mode)
- Validates all required fields
- Handles invalid data gracefully with error messages
- Supports files shared from other devices

### Share Features
- Export data can be shared via:
  - Email
  - Messaging apps
  - Cloud storage
  - Direct file sharing
- Maintains JSON format in shared files

## Security Notes

- No sensitive personal information is included in exports
- All amounts are in Rupiah (Indonesian currency)
- Transaction descriptions are optional and user-provided
- Files are stored locally on device

## Compatibility

- Format version 1.0 is backward compatible
- Future versions will maintain backward compatibility where possible
- Invalid or corrupted files are rejected during import
- Data validation ensures data integrity

## Usage Examples

### Manual Data Entry (for reference)

```json
{
  "id": "manual-entry-1",
  "type": "expense",
  "amount": 25000.0,
  "note": "coffee",
  "description": "Starbucks caramel macchiato",
  "date": "2024-01-15T15:30:00.000Z"
}
```

### Common Transaction Types

Typical transaction notes that users might have:
- **Food**: buying mcd, lunch, dinner, coffee, snacks, groceries
- **Transport**: transportation, fuel, parking, toll, grab
- **Shopping**: clothes, electronics, books, personal care
- **Income**: salary, freelance, bonus, investment, gifts
- **Bills**: electricity, water, internet, phone, rent
- **Entertainment**: movies, games, concerts, streaming