# Azure Data Factory 샘플 파이프라인

[![한국어](https://img.shields.io/badge/Language-한국어-blue)](README.ko.md) [![English](https://img.shields.io/badge/Language-English-red)](README.md)

Azure Data Factory의 Git 통합, 파라미터화된 데이터셋, 액티비티 의존성, 모니터링 기능을 활용한 샘플 프로젝트입니다.

## 핵심 목표

- **버전관리**: ADF Git 통합으로 코드 리뷰, 이력 추적, 협업
- **재사용성**: 파라미터화된 데이터셋으로 중복 제거
- **자동화된 알림**: 성공/실패에 따른 Teams 알림
- **모니터링**: 포탈 대시보드를 통한 파이프라인 관리

---

## 1. ADF Git 통합 (Version Control)

ADF는 Azure DevOps 또는 GitHub와 연동하여 모든 리소스를 JSON 파일로 버전 관리합니다.

### Git 리포지토리 설정

ADF Studio에서 **Manage → Git configuration**에서 Git 연동을 활성화합니다.

![ADF Git Repository 설정](img/adf_gitrepository.png)

| 설정 항목 | 설명 |
|-----------|------|
| Repository type | Azure DevOps Git 또는 GitHub |
| Repository name | 연결할 Git 리포지토리 |
| Collaboration branch | 공동 작업 브랜치 (예: main) |
| Publish branch | 배포용 브랜치 (adf_publish) |
| Root folder | ADF 리소스 저장 경로 |

### 폴더 구조

```
├── dataset/              # 데이터셋 정의
├── factory/              # 팩토리 설정
├── integrationRuntime/   # Integration Runtime 설정
├── linkedService/        # 연결된 서비스 (Blob, PostgreSQL 등)
├── pipeline/             # 파이프라인 정의
├── trigger/              # 스케줄 트리거
├── sample/               # 샘플 데이터 및 스크립트
└── img/                  # 문서용 이미지
```

### 장점

- ✅ 코드 리뷰를 통한 품질 관리
- ✅ 변경 이력 추적 및 롤백
- ✅ 브랜치 전략을 활용한 개발/운영 분리
- ✅ 팀 협업 용이

---

## 2. 파라미터화된 데이터셋 (재사용성)

**핵심**: CSV/테이블마다 데이터셋을 생성하지 않고, **파라미터로 동적 처리**

### 2-1. Blob 데이터셋 (`blob_csv`)

하나의 데이터셋으로 여러 컨테이너와 파일을 처리합니다.

| 파라미터 | 설명 |
|----------|------|
| `p_container` | Blob 컨테이너 이름 |
| `p_filename` | 파일 이름 (와일드카드 지원: `*.csv`) |

![Blob 데이터셋 파라미터](img/datasets_blob_parameter.png)

### 2-2. PostgreSQL 데이터셋 (`pg_table_generic`)

하나의 데이터셋으로 여러 스키마와 테이블을 처리합니다.

| 파라미터 | 설명 |
|----------|------|
| `p_schema` | PostgreSQL 스키마 |
| `p_table` | 테이블 이름 |

![PostgreSQL 데이터셋 파라미터](img/datasets_postgresql_parameter.png)

### 2-3. ForEach + Copy Data 조합

JSON 배열로 여러 소스→타겟 매핑을 정의하고 반복 처리합니다.

```json
[
  {"container":"customers", "filename":"*.csv", "schema":"public", "table":"stg_customers"},
  {"container":"orders", "filename":"*.csv", "schema":"public", "table":"stg_orders"},
  {"container":"orderitems", "filename":"*.csv", "schema":"public", "table":"stg_order_items"},
  {"container":"products", "filename":"*.csv", "schema":"public", "table":"stg_products"}
]
```

![ForEach Items 설정](img/foreach_settings_items_json.png)

Copy Data 액티비티에서 `@item().container`, `@item().table` 등으로 동적 바인딩:

| Source 파라미터 | Sink 파라미터 |
|-----------------|---------------|
| ![Source](img/copydata_source_parameter.png) | ![Sink](img/copydata_sink_parameter.png) |

### 효과: 데이터셋 수 감소

| 기존 방식 | 파라미터화 방식 |
|-----------|-----------------|
| 4개 CSV → 4개 Blob 데이터셋 | 1개 파라미터 데이터셋 |
| 4개 테이블 → 4개 PG 데이터셋 | 1개 파라미터 데이터셋 |
| **총 8개 데이터셋** | **총 2개 데이터셋** |

---

## 3. 액티비티 의존성 조건 (Activity Dependencies)

파이프라인 흐름을 제어하는 4가지 조건:

| 조건 | 설명 |
|------|------|
| ✅ **Succeeded** | 이전 액티비티 성공 시 실행 |
| ❌ **Failed** | 이전 액티비티 실패 시 실행 (에러 핸들링) |
| ✔️ **Completed** | 성공/실패 무관하게 실행 |
| ⏭️ **Skipped** | 이전 액티비티 스킵 시 실행 |

### 샘플 파이프라인 흐름

![파이프라인 전체 흐름](img/sample_pipeline.png)

```
ForEach (Copy Data: Blob → Staging)
         ↓ Succeeded
    ┌────┴────┐
    ↓         ↓
sql_dim_customers  sql_dim_products
    │         │
    └────┬────┘
         ↓ Succeeded
   sql_fact_orders
         ↓ Succeeded
sql_daily_sales_summary
       ↙     ↘
  Succeeded   Failed
      ↓         ↓
notify_success  notify_failure
  (Teams)        (Teams)
```

### Teams 알림 (WebActivity)

성공/실패에 따라 분기하여 Teams 채널에 알림을 전송합니다.

```json
{
  "text": "ADF Success | Pipeline=sample_pipeline | RunId=xxx | Time=2026-01-28T10:00:00Z"
}
```

동적 표현식 활용:
- `@pipeline().Pipeline` - 파이프라인 이름
- `@pipeline().RunId` - 실행 ID
- `@utcNow()` - 현재 시간

---

## 4. 포탈 모니터링

### 4-1. 대시보드 모니터링

전체 파이프라인, 트리거, Integration Runtime 상태를 한눈에 확인할 수 있습니다.

![대시보드 모니터링](img/adfportal_monitor_dashboards.png)

### 4-2. 파이프라인 런 모니터링

개별 실행의 상세 로그를 확인할 수 있습니다:
- 각 액티비티별 소요 시간
- 입출력 데이터 확인
- 오류 메시지 상세 조회

![파이프라인 런 모니터링](img/adfportal_monitor_pipeline_run.png)

---

## 5. 샘플 데이터 및 스크립트

테스트를 위한 샘플 데이터와 스크립트가 포함되어 있습니다.

### 폴더 구조

```
sample/
├── sample_databases/
│   ├── csv/                  # 샘플 CSV 파일
│   │   ├── customers.csv
│   │   ├── orders.csv
│   │   ├── order_items.csv
│   │   └── products.csv
│   ├── schema/               # 테이블 생성 스크립트
│   │   ├── 01_staging.sql    # Staging 테이블
│   │   └── 02_warehouse.sql  # DW 테이블
│   └── sql/                  # 데이터 변환 스크립트
└── sample_pipeline_template/ # 파이프라인 템플릿 (ZIP)
```

### 테이블 구조

#### Staging Tables (1차)
- `stg_customers` - 고객 원천 데이터
- `stg_orders` - 주문 헤더 데이터
- `stg_order_items` - 주문 상세 데이터
- `stg_products` - 제품 원천 데이터

#### Data Warehouse Tables (2차)
- `dw_dim_customers` - 고객 차원 테이블
- `dw_dim_products` - 제품 차원 테이블
- `dw_fact_orders` - 주문 팩트 테이블
- `dw_daily_sales_summary` - 일별 매출 집계 테이블

---

## 6. Quick Start

### 1️⃣ PostgreSQL 테이블 생성

```bash
# Staging 테이블 생성
psql -h <host> -U <user> -d <database> -f sample/sample_databases/schema/01_staging.sql

# DW 테이블 생성
psql -h <host> -U <user> -d <database> -f sample/sample_databases/schema/02_warehouse.sql
```

### 2️⃣ Blob 컨테이너에 CSV 업로드

`sample/sample_databases/csv/` 폴더의 파일을 각 컨테이너에 업로드:
- `customers.csv` → `customers` 컨테이너
- `orders.csv` → `orders` 컨테이너
- `order_items.csv` → `orderitems` 컨테이너
- `products.csv` → `products` 컨테이너

### 3️⃣ Linked Service 설정

- `blobadfdata` - Azure Blob Storage 연결
- `postgresql002` - Azure PostgreSQL 연결

### 4️⃣ 파이프라인 실행

- **수동 실행**: ADF Studio에서 `sample_pipeline` 트리거
- **스케줄 실행**: `Every 20min` 트리거 활성화

---

## 라이선스

이 프로젝트는 내부 교육 및 테스트 목적으로 작성되었습니다.
