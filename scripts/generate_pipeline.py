"""
ADF Pipeline JSON 생성기
- Python으로 파이프라인 JSON 파일을 생성합니다.
- 생성된 JSON은 Git에 커밋 후 ADF에서 Publish하면 됩니다.
"""

import json
import os


def create_copy_pipeline(table_name: str, source_dataset: str, sink_dataset: str) -> dict:
    """
    PostgreSQL → MySQL Copy 파이프라인 생성
    SDK 모델 대신 직접 딕셔너리로 생성 (더 간단하고 ADF 형식과 일치)
    """
    pipeline = {
        "name": f"PG_to_MYSQL_{table_name.capitalize()}",
        "activities": [
            {
                "name": f"Copy {table_name}",
                "type": "Copy",
                "dependsOn": [],
                "policy": {
                    "timeout": "0.12:00:00",
                    "retry": 0,
                    "retryIntervalInSeconds": 30,
                    "secureOutput": False,
                    "secureInput": False
                },
                "userProperties": [],
                "typeProperties": {
                    "source": {
                        "type": "AzurePostgreSqlSource",
                        "partitionOption": "None",
                        "queryTimeout": "02:00:00"
                    },
                    "sink": {
                        "type": "AzureMySqlSink",
                        "writeBatchSize": 10000,
                        "writeBatchTimeout": "00:00:30"
                    },
                    "enableStaging": False
                },
                "inputs": [
                    {
                        "referenceName": source_dataset,
                        "type": "DatasetReference"
                    }
                ],
                "outputs": [
                    {
                        "referenceName": sink_dataset,
                        "type": "DatasetReference"
                    }
                ]
            }
        ],
        "annotations": []
    }
    return pipeline


def save_pipeline_json(pipeline_dict: dict, output_path: str):
    """
    파이프라인 딕셔너리를 ADF 형식 JSON 파일로 저장
    """
    # ADF 형식으로 변환 (name + properties 구조)
    adf_format = {
        "name": pipeline_dict.get("name", os.path.basename(output_path).replace(".json", "")),
        "properties": {
            "activities": pipeline_dict.get("activities", []),
            "annotations": pipeline_dict.get("annotations", [])
        }
    }
    
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(adf_format, f, indent="\t", ensure_ascii=False)
    
    print(f"✅ 파이프라인 생성됨: {output_path}")


def create_dataset_json(table_name: str, dataset_name: str, linked_service: str, db_type: str, output_dir: str):
    """
    데이터셋 JSON 파일 생성
    """
    if db_type == "postgresql":
        dataset = {
            "name": dataset_name,
            "properties": {
                "linkedServiceName": {
                    "referenceName": linked_service,
                    "type": "LinkedServiceReference"
                },
                "annotations": [],
                "type": "AzurePostgreSqlTable",
                "schema": [],
                "typeProperties": {
                    "schema": "public",
                    "table": table_name
                }
            }
        }
    else:  # mysql
        dataset = {
            "name": dataset_name,
            "properties": {
                "linkedServiceName": {
                    "referenceName": linked_service,
                    "type": "LinkedServiceReference"
                },
                "annotations": [],
                "type": "AzureMySqlTable",
                "schema": [],
                "typeProperties": {
                    "tableName": table_name
                }
            }
        }
    
    output_path = os.path.join(output_dir, f"{dataset_name}.json")
    os.makedirs(output_dir, exist_ok=True)
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(dataset, f, indent="\t", ensure_ascii=False)
    
    print(f"✅ 데이터셋 생성됨: {output_path}")


def main():
    # 프로젝트 루트 경로
    project_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    pipeline_dir = os.path.join(project_root, "pipeline")
    dataset_dir = os.path.join(project_root, "dataset")
    
    # 복사할 테이블 목록 정의
    tables = [
        {"name": "payment", "source": "ps_payment", "sink": "my_payment"},
    ]
    
    print("🚀 ADF 파이프라인 및 데이터셋 JSON 생성 시작...\n")
    
    for table in tables:
        # 1. 데이터셋 생성
        create_dataset_json(
            table_name=table["name"],
            dataset_name=table["source"],
            linked_service="postgresql002",
            db_type="postgresql",
            output_dir=dataset_dir
        )
        create_dataset_json(
            table_name=table["name"],
            dataset_name=table["sink"],
            linked_service="mysql002",
            db_type="mysql",
            output_dir=dataset_dir
        )
        
        # 2. 파이프라인 생성
        pipeline_dict = create_copy_pipeline(
            table_name=table["name"],
            source_dataset=table["source"],
            sink_dataset=table["sink"]
        )
        
        # 파이프라인 이름 설정
        pipeline_name = f"PG_to_MYSQL_{table['name'].capitalize()}"
        pipeline_dict["name"] = pipeline_name
        
        output_path = os.path.join(pipeline_dir, f"{pipeline_name}.json")
        save_pipeline_json(pipeline_dict, output_path)
    
    print(f"\n🎉 완료! {len(tables)}개 파이프라인 + 데이터셋 생성됨")
    print("👉 다음 단계: git add → commit → push → ADF에서 Publish")


if __name__ == "__main__":
    main()
