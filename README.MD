# Data Engineering Mentor Program
## 1. Set up project

1.1 In directory `./postgres-setup` set up .env file for postgres server <br> 
1.2 Then open terminal and write docker-compose up -d <br>
1.3 You can connect your postgre db with any ui provider like DBeaver

## 2. Import data

2.1 In DBeaver select `data_engineering_test` database and open new SQL script (Ctrl+]) <br>
2.2 Paste `./scripts/import_data.sql` into it <br>
2.3 Run whole script with **Alt+X** (not Ctrl+Enter, it runs only one statement) <br>
2.4 Refresh database (F5), you will see 2 schemas: <br>
`raw` - csv files as they are (all columns text) <br>
`clean` - cleaned `customers`, `orders`, `products` tables <br>
2.5 Cleaning steps in script: <br>
**customers** - full name divided into first and last name with first letter capital, city names standardized (Bakı, Gəncə, Sumqayıt, Lənkəran, Şəki), sign up dates converted to one date format, empty emails saved as NULL, duplicates removed <br>
**orders** - order dates converted to one timestamp format, status standardized (completed, cancelled, refunded), unit prices converted to numbers, duplicates removed. Orders without customer id are not dropped, they are assigned to `UNKNOWN` customer <br>
**products** - categories standardized, prices converted to numbers `22 AZN`, `25,00` → 22.00, 25.00, missing prices filled with average price of same category `price_is_imputed` = true