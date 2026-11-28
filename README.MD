# Data Engineering Mentor Program
## 1. Set up project

1.1 In directory `./postgres-setup` set up .env file for postgres server <br> 
1.2 Then open terminal and write docker-compose up -d <br>
1.3 You can connect your postgre db with any ui provider like DBeaver

## 2. Import data

2.1 In DBeaver, select the `data_engineering_test` database and open a new SQL script (SQL Editor → New SQL script, or Ctrl+]) <br>
2.2 Paste the script below into it <br>
2.3 Run the whole script with **Alt+X** (Execute SQL Script). Ctrl+Enter runs only the statement under the cursor, which leaves the earlier statements unrun. <br>
2.4 Refresh the database (F5) and you will see the `raw` schema with the `customers`, `products` and `orders` tables
