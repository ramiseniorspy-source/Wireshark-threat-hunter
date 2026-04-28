# Network Threat Hunter (NOC Analyzer)

An automated network traffic analysis tool built in PowerShell. This utility performs silent, macro-level captures using `tshark` and leverages local Large Language Models (LLMs) for automated behavioral analysis and executive reporting.

## 🏗 Architecture

The system follows a three-stage pipeline:

1.  **Data Collection (TShark)**: 
    - Executes a non-intrusive 30-second capture on the target network interface.
    - Generates Protocol Hierarchy Statistics (PHS) to provide a high-level overview without inspecting sensitive packet payloads.
2.  **Processing (Inference Integration)**:
    - Compiles the statistical metadata into a structured payload.
    - Transmits the data to a local inference engine (Ollama) via REST API.
3.  **Analysis Engine (Local LLM)**:
    - Analyzes traffic patterns for anomalies such as broadcast storms, unusual UDP spikes, or potential port scans.
    - Generates a concise technical summary of network health directly to the console.

## 📦 Prerequisites

*   **Wireshark (TShark)**: Must be installed and available in the system `PATH`.
*   **Ollama**: Must be running locally (default: `http://localhost:11434`).
*   **Target Model**: The default model is `qwen2.5-coder:14b`. You can pull it using:
    ```powershell
    ollama run qwen2.5-coder:14b
    ```

## 🚀 Usage

1.  **Administrative Privileges**: Run PowerShell as Administrator to allow network interface access.
2.  **Execution Policy**: Ensure your execution policy allows script execution:
    ```powershell
    Set-ExecutionPolicy Bypass -Scope Process -Force
    ```
3.  **Run the Analyzer**:
    ```powershell
    .\NOC_Analyzer.ps1
    ```

### Optional Parameters
*   `-Mock`: Run the script with simulated data to verify the pipeline without a live capture or LLM connection.

## 🛠 Project Structure

*   `NOC_Analyzer.ps1`: Standard protocol hierarchy analyzer.
*   `NOC_Interactive_Analyzer.ps1`: Allows custom research queries on captured data.
*   `NOC_Batch_Analyzer.ps1`: Advanced script for processing large captures through multi-tier synthesis.
*   `run_test.ps1`: Automated test suite for dependency and logic verification.

---
*Disclaimer: This tool is intended for network monitoring and educational purposes only.*
