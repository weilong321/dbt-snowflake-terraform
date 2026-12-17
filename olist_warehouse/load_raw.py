import os
from pathlib import Path
import snowflake.connector

SEEDS = Path(__file__).parent / "seeds"

TABLES = {
    "OLIST_ORDERS_DATASET": ("olist_orders_dataset.csv", """
        order_id VARCHAR, customer_id VARCHAR, order_status VARCHAR,
        order_purchase_timestamp TIMESTAMP_NTZ, order_approved_at TIMESTAMP_NTZ,
        order_delivered_carrier_date TIMESTAMP_NTZ,
        order_delivered_customer_date TIMESTAMP_NTZ,
        order_estimated_delivery_date TIMESTAMP_NTZ"""),
    "OLIST_ORDER_ITEMS_DATASET": ("olist_order_items_dataset.csv", """
        order_id VARCHAR, order_item_id NUMBER, product_id VARCHAR,
        seller_id VARCHAR, shipping_limit_date TIMESTAMP_NTZ,
        price NUMBER(10,2), freight_value NUMBER(10,2)"""),
    "OLIST_ORDER_PAYMENTS_DATASET": ("olist_order_payments_dataset.csv", """
        order_id VARCHAR, payment_sequential NUMBER, payment_type VARCHAR,
        payment_installments NUMBER, payment_value NUMBER(10,2)"""),
    "OLIST_ORDER_REVIEWS_DATASET": ("olist_order_reviews_dataset.csv", """
        review_id VARCHAR, order_id VARCHAR, review_score NUMBER(1,0),
        review_comment_title VARCHAR, review_comment_message VARCHAR,
        review_creation_date TIMESTAMP_NTZ, review_answer_timestamp TIMESTAMP_NTZ"""),
    "OLIST_CUSTOMERS_DATASET": ("olist_customers_dataset.csv", """
        customer_id VARCHAR, customer_unique_id VARCHAR,
        customer_zip_code_prefix NUMBER, customer_city VARCHAR,
        customer_state VARCHAR"""),
    "OLIST_SELLERS_DATASET": ("olist_sellers_dataset.csv", """
        seller_id VARCHAR, seller_zip_code_prefix NUMBER,
        seller_city VARCHAR, seller_state VARCHAR"""),
    "OLIST_PRODUCTS_DATASET": ("olist_products_dataset.csv", """
        product_id VARCHAR, product_category_name VARCHAR,
        product_name_lenght NUMBER, product_description_lenght NUMBER,
        product_photos_qty NUMBER, product_weight_g NUMBER,
        product_length_cm NUMBER, product_height_cm NUMBER,
        product_width_cm NUMBER"""),
    "PRODUCT_CATEGORY_NAME_TRANSLATION": ("product_category_name_translation.csv", """
        product_category_name VARCHAR, product_category_name_english VARCHAR"""),
}

conn = snowflake.connector.connect(
    account='TDPHKJW-KW13179',
    user='MTTHWCHN123@GMAIL.COM',
    password='Pigupigu123321!',
    role="ACCOUNTADMIN",
    warehouse='"dbt-snowflake-terraform"',
)
cur = conn.cursor()
cur.execute("USE ROLE ACCOUNTADMIN")
cur.execute("USE WAREHOUSE OLIST_PROD_WH")

cur.execute("USE DATABASE OLIST_PROD")
cur.execute("USE SCHEMA RAW")
cur.execute("""
    CREATE OR REPLACE FILE FORMAT olist_csv
    TYPE = CSV SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('', 'NULL') EMPTY_FIELD_AS_NULL = TRUE
""")

for table, (fname, cols) in TABLES.items():
    path = (SEEDS / fname).resolve().as_posix()
    cur.execute(f"CREATE OR REPLACE TABLE {table} ({cols})")
    cur.execute(f"PUT 'file://{path}' @%{table} OVERWRITE=TRUE")
    cur.execute(f"COPY INTO {table} FROM @%{table} FILE_FORMAT = (FORMAT_NAME = 'olist_csv')")
    cur.execute(f"SELECT COUNT(*) FROM {table}")
    print(table, cur.fetchone()[0])

conn.close()