import os
from dotenv import load_dotenv


def load_environment_variables(path='.env'):
    """
    從 .env 檔案載入環境變數至目前的執行階段。
    這讓 Robot Framework 可以透過 %{VAR} 的語法來使用這些變數。
    """
    # 建立 .env 檔案的絕對路徑
    env_path = os.path.join(os.path.dirname(__file__), path)
    
    if not os.path.exists(env_path):
        raise Exception(f"找不到 .env 檔案，路徑: {os.path.abspath(env_path)}")
        
    load_dotenv(dotenv_path=env_path)
    print(f"已從 {os.path.abspath(env_path)} 載入環境變數")