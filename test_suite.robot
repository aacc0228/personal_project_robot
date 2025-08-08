*** Settings ***
Documentation     測試 IT 智慧儀表板的前端功能，並與後端資料庫進行驗證。
Library           SeleniumLibrary
Library           DataHandler.py
Library           Collections

Suite Setup       Prepare Test Environment
Suite Teardown    Cleanup Test Environment

*** Variables ***
${BROWSER}        Chrome
${APP_URL}        http://127.0.0.1:5000
${TEST_DATE}      2025-07-21
${FIRST_STATUS}   未開始
${FIRST_TICKET}   20250721001

*** Test Cases ***
驗證儀表板日誌功能
    [Documentation]    執行一系列的 UI 測試，包括驗證資料載入、分頁、篩選和更新。
    [Tags]             ui    dashboard

    Verify Initial Page Load And Data
    Verify Pagination Works Correctly
    Verify Updating A Log Status
    Verify Filtering By Ticket Number
    Verify Updating Status To Completed

驗證 IT 知識庫問答功能
    [Documentation]    測試知識庫問答功能，包括內部知識庫、外部知識庫和非 IT 問題。
    [Tags]             qa   ai

    Switch To QA Tab
    Test Internal Knowledge Base Question
    Test General IT Question
    Test Non IT Question

*** Keywords ***
Prepare Test Environment
    Log To Console    \n--- 測試環境準備 ---
    Delete Test Log Records    ${TEST_DATE}
    Insert Ten Log Records     ${TEST_DATE}
    Open Browser      ${APP_URL}    ${BROWSER}
    Set Selenium Implicit Wait    5s

Cleanup Test Environment
    Log To Console    \n--- 測試環境清理 ---
    Delete Test Log Records    ${TEST_DATE}
    Close Browser

# --- 日誌功能關鍵字 ---
Verify Initial Page Load And Data
    Wait Until Element Is Visible    id=logs-table-body
    Table Body Should Contain Rows    5
    ${pagination_text}=    Get Text    xpath=//div[@id='pagination-controls']/span
    Should Contain    ${pagination_text}    第 1 頁，共 7 頁 (總計 34 筆)
    Element Should Contain    xpath=//tbody[@id='logs-table-body']/tr[1]    這是第 1 筆
    Element Should Contain    xpath=//tbody[@id='logs-table-body']/tr[1]    ${FIRST_STATUS}

Table Body Should Contain Rows
    [Arguments]    ${expected_rows}
    ${row_count}=    Get Element Count    xpath=//tbody[@id='logs-table-body']/tr
    Should Be Equal As Integers    ${row_count}    ${expected_rows}

Verify Pagination Works Correctly
    Log To Console    \n--- 驗證分頁功能 ---
    Click Element    xpath=//button[text()='下一頁']
    Wait Until Page Contains Element    xpath=//tbody[@id='logs-table-body']/tr[1]
    Table Body Should Contain Rows    5
    ${pagination_text}=    Get Text    xpath=//div[@id='pagination-controls']/span
    Should Contain    ${pagination_text}    第 2 頁，共 7 頁 (總計 34 筆)

    Click Element    xpath=//button[text()='上一頁']
    Wait Until Page Contains Element    xpath=//tbody[@id='logs-table-body']/tr[1]
    Table Body Should Contain Rows    5

Verify Filtering By Ticket Number
    Log To Console    \n--- 驗證篩選功能 ---
    Input Text      id=filter-ticket    ${FIRST_TICKET}
    Click Button    id=filter-search-btn
    Wait Until Page Contains Element    xpath=//tbody/tr[1]
    Table Body Should Contain Rows    1
    Element Should Contain    xpath=//tbody/tr[1]    ${FIRST_TICKET}

    Click Button    id=filter-clear-btn
    Wait Until Page Contains Element    xpath=//tbody[@id='logs-table-body']/tr[5]
    Table Body Should Contain Rows    5

Verify Updating A Log Status
    [Documentation]    這個關鍵字現在的名稱已改為驗證"建立"與更新，以符合新的測試流程。
    Log To Console    \n--- 驗證建立單號與更新狀態 ---
    # 鎖定第一行進行操作，因為它沒有處理單號
    ${row_locator}=    Set Variable    xpath=//tbody/tr[1]
    Wait Until Element Is Visible    ${row_locator}

    # 在處理單號輸入框中輸入新的單號
    Input Text    ${row_locator}//td[4]/input    ${FIRST_TICKET}

    # 更新狀態為 "進行中"
    Select From List By Value    ${row_locator}//select    進行中
    Click Element    ${row_locator}//button[text()='更新']

    # 等待成功訊息出現
    Wait Until Element Is Visible    xpath=//div[@id='notification' and contains(text(), '更新成功')]
    # 等待表格刷新
    Wait Until Element Is Visible    ${row_locator}//button[text()='更新']

    # 驗證 UI 上的狀態顯示
    ${status_display}=    Get Text    ${row_locator}/td[1]
    Should Contain    ${status_display}    進行中

    # 呼叫 Python 關鍵字，直接從資料庫驗證
    ${log_details}=    Get Log Details By Ticket Number    ${FIRST_TICKET}
    # 使用我們自訂的關鍵字來驗證物件不是 None
    Log Details Should Exist    ${log_details}
    Should Be Equal As Strings    ${log_details['status']}    進行中
    Log To Console    資料庫驗證成功：${FIRST_TICKET} 的狀態已更新為 "進行中"。

Verify Updating Status To Completed
    [Documentation]    這個關鍵字驗證了將狀態更新為 "已完成"，並檢查更新按鈕是否消失。
    Log To Console    \n--- 驗證更新狀態至已完成 ---
    # 找到之前已更新為 "進行中" 的那一行
    ${row_locator}=    Set Variable    xpath=//tbody/tr[td[contains(text(), '${FIRST_TICKET}')]]
    Wait Until Element Is Visible    ${row_locator}

    # 更新狀態為 "已完成"
    Select From List By Value    ${row_locator}//select    已完成
    Click Element    ${row_locator}//button[text()='更新']

    # 等待成功訊息出現
    Wait Until Element Is Visible    xpath=//div[@id='notification' and contains(text(), '更新成功')]
    # 等待一小段時間讓 DOM 完全刷新
    Sleep    3s

    # 關鍵驗證：更新按鈕和狀態下拉選單應該消失
    Element Should Not Be Visible    ${row_locator}//button[text()='更新']
    Element Should Not Be Visible    ${row_locator}//select
    Log To Console    UI 驗證成功：更新按鈕與狀態選單已消失。

    # 驗證 UI 上的狀態顯示
    Element Should Contain    ${row_locator}/td[1]    已完成

    # 呼叫 Python 關鍵字，直接從資料庫驗證
    ${log_details}=    Get Log Details By Ticket Number    ${FIRST_TICKET}
    Log Details Should Exist    ${log_details}
    Should Be Equal As Strings    ${log_details['status']}    已完成
    Log To Console    資料庫驗證成功：${FIRST_TICKET} 的狀態已更新為 "已完成"。

# --- IT 知識庫問答功能關鍵字 ---
Switch To QA Tab
    Log To Console    \n--- 切換至 IT 知識庫問答頁籤 ---
    Click Element    id=tab-btn-qa
    Wait Until Element Is Visible    id=tab-content-qa
    Element Should Be Visible    id=qa-form

Test Internal Knowledge Base Question
    Log To Console    \n--- 測試內部知識庫問題 ---
    Input Text    id=it-question-input    密碼設定有什麼規則？
    Click Button    id=qa-submit-btn
    Wait Until Element Is Not Visible    id=qa-loader    timeout=20s
    Wait Until Page Contains    密碼長度至少需 12 個字元    timeout=10s
    Element Should Contain    id=qa-answer-output    必須包含英文大寫、小寫、數字和特殊符號

Test General IT Question
    Log To Console    \n--- 測試外部 IT 知識庫問題 ---
    Input Text    id=it-question-input    CHROME如何清CACHE
    Click Button    id=qa-submit-btn
    Wait Until Element Is Not Visible    id=qa-loader    timeout=20s
    Wait Until Page Contains    清除瀏覽資料    timeout=10s
    Element Should Contain    id=qa-answer-output    時間範圍

Test Non IT Question
    Log To Console    \n--- 測試非 IT 相關問題 ---
    Input Text    id=it-question-input    最近有什麼好看的電影
    Click Button    id=qa-submit-btn
    Wait Until Element Is Not Visible    id=qa-loader    timeout=20s
    Wait Until Page Contains    抱歉    timeout=10s
    Element Should Contain    id=qa-answer-output    抱歉，我只回答 IT 技術相關的問題。
