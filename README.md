# Simple Redshift Pipeline

[![dbt CI (parse only, no Redshift connection)](https://github.com/congminh-de/simple_redshift_pipeline/actions/workflows/dbt_ci.yml/badge.svg)](https://github.com/congminh-de/simple_redshift_pipeline/actions/workflows/dbt_ci.yml)
![Python 3.12](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![AWS Redshift](https://img.shields.io/badge/Amazon_Redshift-Data_Warehouse-527FFF?logo=amazon-aws&logoColor=white)
![dbt](https://img.shields.io/badge/dbt-Core_1.11-FF694B?logo=dbt&logoColor=white)
![Dagster](https://img.shields.io/badge/Dagster-Orchestrator-4F46E5?logo=dagster&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?logo=terraform&logoColor=white)

## 1. Bối cảnh

Đây là một pipeline dữ liệu mô phỏng theo pattern **modern data stack** thường gặp: dữ liệu thô đổ vào object storage (S3), nạp vào data warehouse (Redshift), transform bằng dbt, và toàn bộ được orchestrate tự động bằng Dagster thay vì chạy tay từng bước.

Nói thẳng: dataset và khối lượng dữ liệu ở đây rất nhỏ so với một hệ thống ngân hàng thật — mục đích chính của repo là làm quen tay với từng công cụ trong modern data stack và luyện đúng **pattern vận hành** (idempotent ingest, orchestration chạy đúng thứ tự phụ thuộc, CI kiểm tra trước merge, kết nối BI qua private network), chứ không phải xây một hệ thống production quy mô thật. Các quyết định kỹ thuật trong repo (governance, CI, networking) đều được đơn giản hóa có chủ đích cho quy mô 1 người vận hành, và được ghi lại rõ ràng trong `00_project_charter.md` (Bổ sung sau).

## 2. Kiến trúc repo

```
aws-bank/
  infra/                                          
    main.tf outputs.tf providers.tf variables.tf dev.tfvars     
    modules/
      iam/
      redshift/
        main.tf          
        variables.tf      
        outputs.tf        
      ec2_dagster/
  dbt/
    banking_analytics/
      dbt_project.yml packages.yml profiles.yml.template
      models/
        staging/
          _models.yml
          _sources.yml                            
          stg_banking_transactions.sql             
        intermediate/
          _models.yml
          int_customer_base.sql
          int_customer_rfm.sql
          int_customer_rfm_segment.sql
          int_customer_risk.sql
        marts/
          _models.yml
          fct_banking_transactions.sql             
          customer_summary.sql                     
          customer_cohort_base.sql
          cohort_retention.sql
  orchestration/
    dagster_banking/
      project.py assets.py definitions.py    
  scripts/
    load_redshift_env.sh
  .github/workflows/
    dbt_ci.yml                                     
  .gitignore                                       
  docs/                                  
  README.md
```

Ý nghĩa từng phần:

| Thư mục / File | Vai trò |
|---|---|
| `infra/` | Toàn bộ hạ tầng AWS (Redshift, EC2, IAM, networking) định nghĩa bằng Terraform — reproducible qua `terraform apply`, không tạo tay qua console. |
| `infra/modules/redshift/` | Module Terraform dựng cluster Redshift (`ra3.xlplus`), subnet group, và Secrets Manager cho master password. |
| `infra/modules/ec2_dagster/` | Module dựng EC2 chạy Dagster + dbt — pipeline chạy hẳn trên EC2, không tunnel về máy local. |
| `dbt/banking_analytics/models/staging/` | Lớp passthrough — chỉ cast kiểu dữ liệu từ raw, không chứa business logic. |
| `dbt/banking_analytics/models/intermediate/` | Toàn bộ business logic: RFM, risk tier, ranking khách hàng. |
| `dbt/banking_analytics/models/marts/` | Lớp phục vụ báo cáo — bảng fact/dim cuối cùng mà Power BI đọc vào. |
| `dbt/banking_analytics/tests/singular/` | Test tùy chỉnh cho logic không cover được bằng generic test (dedup determinism). |
| `orchestration/dagster_banking/` | Định nghĩa asset graph và `full_pipeline_job` — 1 lệnh chạy toàn bộ pipeline theo đúng thứ tự phụ thuộc. |
| `.github/workflows/dbt_ci.yml` | CI chạy `dbt parse` trên mọi pull request — bắt lỗi cấu trúc project trước khi merge. |
| `00_project_charter.md` / `01_tech_spec.md` | Tài liệu đầy đủ về bài toán, quyết định kiến trúc, và chi tiết kỹ thuật từng phần. (Bổ sung sau) |

## 3. Kiến trúc dữ liệu

![Data Architecture](docs/architecture-diagram.svg)

Luồng dữ liệu: file CSV thô nằm ở S3 → Dagster kích hoạt asset copy dữ liệu vào Redshift theo pattern **stage-rồi-swap** (đảm bảo idempotent, không nhân đôi dữ liệu khi chạy lại) → dbt transform qua 3 lớp `raw_data → staging → intermediate → marts` ngay trong Redshift → Power BI đọc trực tiếp từ lớp `marts`. Toàn bộ Dagster và dbt chạy trên 1 EC2 instance, không phụ thuộc máy cá nhân.

## 4. Output & Dashboard

Output cuối cùng của pipeline là 4 bảng ở lớp `marts`, phục vụ 3 nhóm phân tích khách hàng:

- **`fct_banking_transactions`** — bảng fact giao dịch, đơn vị phân tích nhỏ nhất.
- **`customer_summary`** — bảng dim tổng hợp theo khách hàng, gồm phân khúc RFM và risk tier.
- **`customer_cohort_base`**, **`cohort_retention`** — phục vụ phân tích duy trì khách hàng theo cohort thời gian gia nhập.

Dashboard Power BI được xây dựng trước dữ liệu này; pipeline trong repo bổ sung phần xử lý dữ liệu phía sau để dashboard có nguồn dữ liệu chuẩn hóa, kiểm chứng được, thay vì nạp tay một lần rồi thôi.

🔗 **Dashboard:** [dán link Power BI tại đây]
