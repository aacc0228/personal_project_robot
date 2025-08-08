# DataHandler.py
import os
import pyodbc
from datetime import datetime
from dotenv import load_dotenv

# --- 設定 ---
# 載入 .env 檔案中的環境變數
load_dotenv()

# 從 .env 檔案中讀取分離的資料庫連線設定
SERVER = os.environ.get("AZURE_SQL_SERVER")
DATABASE = os.environ.get("AZURE_SQL_DATABASE")
USERNAME = os.environ.get("AZURE_SQL_USERNAME")
PASSWORD = os.environ.get("AZURE_SQL_PASSWORD")
TABLE_NAME = "LOG_DATA"

def _get_db_connection():
    """根據環境變數建立並回傳一個資料庫連線。"""
    if not all([SERVER, DATABASE, USERNAME, PASSWORD]):
        raise ValueError("錯誤：.env 檔案中缺少 AZURE_SQL_SERVER, AZURE_SQL_DATABASE, AZURE_SQL_USERNAME, 或 AZURE_SQL_PASSWORD 其中一項設定。")

    conn_str = (
        f"Driver={{ODBC Driver 17 for SQL Server}};"
        f"Server=tcp:{SERVER},1433;"
        f"Database={DATABASE};"
        f"Uid={USERNAME};"
        f"Pwd={{{PASSWORD}}};"
        f"Encrypt=yes;"
        f"TrustServerCertificate=no;"
        f"Connection Timeout=30;"
    )
    
    try:
        conn = pyodbc.connect(conn_str)
        print("成功連接到 Azure SQL 資料庫。")
        return conn
    except pyodbc.Error as ex:
        sqlstate = ex.args[0]
        print(f"資料庫連接失敗: {sqlstate}")
        raise

def insert_ten_log_records(log_date_str: str):
    """
    在 LOG_DATA 表中插入10筆初始測試資料。
    只寫入 log_date, log_data, status, create_time，ticker_number 為 NULL。
    """
    conn = _get_db_connection()
    cursor = conn.cursor()
    print(f"準備在資料表 '{TABLE_NAME}' 中寫入10筆初始資料...")

    try:
        log_date = datetime.strptime(log_date_str, '%Y-%m-%d').date()
        status = "未開始"  # 根據使用者要求，狀態固定為 '未開始'

        for i in range(1, 11):
            log_data = f"這是第 {i} 筆 Robot Framework 的自動化測試日誌。"
            # SQL INSERT 語句已修改，不再包含 ticker_number
            sql = f"""
                INSERT INTO {TABLE_NAME} (log_date, log_data, status, create_time)
                VALUES (?, ?, ?, GETDATE())
            """
            cursor.execute(sql, log_date, log_data, status)
            print(f"  -> 已插入第 {i} 筆記錄 (狀態: {status})。")
        
        conn.commit()
        print("10筆初始資料已成功提交。")
        return f"成功插入10筆日期為 {log_date_str} 的初始記錄。"
    except Exception as e:
        conn.rollback()
        print(f"資料插入失敗，交易已回滾: {e}")
        raise
    finally:
        cursor.close()
        conn.close()
        print("資料庫連線已關閉。")


def delete_test_log_records(log_date_str: str):
    """
    刪除 LOG_DATA 表中指定日期的所有測試資料。
    """
    conn = _get_db_connection()
    cursor = conn.cursor()
    log_date = datetime.strptime(log_date_str, '%Y-%m-%d').date()
    print(f"準備從資料表 '{TABLE_NAME}' 中刪除日期為 '{log_date_str}' 的資料...")

    try:
        sql = f"DELETE FROM {TABLE_NAME} WHERE log_date = ?"
        cursor.execute(sql, log_date)
        deleted_count = cursor.rowcount
        conn.commit()
        print(f"成功刪除 {deleted_count} 筆資料並已提交。")
        return f"成功刪除 {deleted_count} 筆日期為 {log_date_str} 的記錄。"
    except Exception as e:
        conn.rollback()
        print(f"資料刪除失敗，交易已回滾: {e}")
        raise
    finally:
        cursor.close()
        conn.close()
        print("資料庫連線已關閉。")


def verify_log_record_count(log_date_str: str) -> int:
    """
    驗證 LOG_DATA 表中指定日期的資料筆數。
    """
    conn = _get_db_connection()
    cursor = conn.cursor()
    log_date = datetime.strptime(log_date_str, '%Y-%m-%d').date()
    print(f"正在查詢資料表 '{TABLE_NAME}' 中日期為 '{log_date_str}' 的資料筆數...")

    try:
        sql = f"SELECT COUNT(*) FROM {TABLE_NAME} WHERE log_date = ?"
        cursor.execute(sql, log_date)
        count = cursor.fetchone()[0]
        print(f"查詢到 {count} 筆資料。")
        return count
    finally:
        cursor.close()
        conn.close()
        print("資料庫連線已關閉。")

def get_log_details_by_ticket_number(ticket_number: str):
    """
    根據 ticket_number 查詢單筆 log 的詳細資訊 (狀態等)。
    """
    conn = _get_db_connection()
    cursor = conn.cursor()
    print(f"正在查詢 ticket_number 為 '{ticket_number}' 的日誌詳細資訊...")
    try:
        sql = f"SELECT log_id, status, ticket_number FROM {TABLE_NAME} WHERE ticket_number = ?"
        cursor.execute(sql, ticket_number)
        columns = [column[0] for column in cursor.description]
        row = cursor.fetchone()
        if row:
            log_details = dict(zip(columns, row))
            print(f"查詢結果: {log_details}")
            return log_details
        print("找不到對應的日誌。")
        return None
    finally:
        cursor.close()
        conn.close()
        print("資料庫連線已關閉。")

def log_details_should_exist(log_details):
    """
    驗證傳入的 log_details 物件不是 None。
    """
    if log_details is None:
        raise AssertionError("預期應找到日誌詳細資訊，但結果為 None。")
    print(f"驗證成功：日誌詳細資訊存在 -> {log_details}")
