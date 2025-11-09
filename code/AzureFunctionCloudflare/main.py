# This is function version 2.0.0 supporting python > 3.9

import os
import asyncio
from azure.identity.aio import DefaultAzureCredential
from azure.monitor.ingestion.aio import LogsIngestionClient 
from azure.storage.blob.aio import ContainerClient
import json
import logging
import azure.functions as func
import re
import time
from json import JSONDecodeError
import traceback

from .sentinel_connector_async import AzureSentinelConnectorAsync

logging.getLogger(
    'azure.core.pipeline.policies.http_logging_policy').setLevel(logging.ERROR)
logging.getLogger('charset_normalizer').setLevel(logging.ERROR)

STORAGE_ACCOUNT_NAME = os.environ['STORAGE_ACCOUNT_NAME']
CONTAINER_NAME = os.environ['CONTAINER_NAME']

# Connection to Blob Storage should be made using managed identity
# Connection to Azure Sentinel should be made using managed identity, DCR and new API. 
DCR_ENDPOINT_URI = os.environ.get('DCR_ENDPOINT_URI', None)
DCR_IMMUTABLE_ID = os.environ.get('DCR_IMMUTABLE_ID', None)
DCR_STREAM_NAME = os.environ.get('DCR_STREAM_NAME', None)
    
MAX_SCRIPT_EXEC_TIME_MINUTES = 5
LINE_SEPARATOR = os.environ.get(
    'lineSeparator',  '[\n\r\x0b\v\x0c\f\x1c\x1d\x85\x1e\u2028\u2029]+')

# Defines how many files can be processed simultaneously
MAX_CONCURRENT_PROCESSING_FILES = int(
    os.environ.get('MAX_CONCURRENT_PROCESSING_FILES', 10))

# Defines page size while listing files from blob storage. New page is not processed while old page is processing.
MAX_PAGE_SIZE = int(MAX_CONCURRENT_PROCESSING_FILES * 20)

# Defines max number of events that can be sent in one request to Azure Sentinel
MAX_BUCKET_SIZE = int(os.environ.get('MAX_BUCKET_SIZE', 2000))

# Defines max chunk download size for blob storage in MB
MAX_CHUNK_SIZE_MB = int(os.environ.get('MAX_CHUNK_SIZE_MB', 1))

async def main(mytimer: func.TimerRequest):
    try:
        logging.info('Starting script')
        logging.info('Concurrency parameters: MAX_CONCURRENT_PROCESSING_FILES {}, MAX_PAGE_SIZE {}, MAX_BUCKET_SIZE {}.'.format(
            MAX_CONCURRENT_PROCESSING_FILES, MAX_PAGE_SIZE, MAX_BUCKET_SIZE))
        
        logging.info('Using managed identity for authentication to storage account.')
        async with DefaultAzureCredential() as managed_identity_credentials:
            conn = AzureBlobStorageConnector(
                container_name=CONTAINER_NAME, 
                storage_account_name=STORAGE_ACCOUNT_NAME,
                managed_identity_credentials=managed_identity_credentials,
                max_concurrent_processing_files=MAX_CONCURRENT_PROCESSING_FILES)
            container_client = conn._create_container_client_with_managed_identity()

            async with container_client:
                cors = []
                async for blob in conn.get_blobs():
                    try:
                        cor = conn.process_blob(blob, container_client)
                        cors.append(cor)
                    except Exception as e:
                        logging.error(f'Exception in processing blob is {e}')
                    if len(cors) >= MAX_PAGE_SIZE:
                        await asyncio.gather(*cors)
                        cors = []
                    if conn.check_if_script_runs_too_long():
                        logging.info(
                            'Script is running too long. Stop processing new blobs.')
                        break

                if cors:
                    await asyncio.gather(*cors)
                    logging.info('Processed {} files with {} events.'.format(
                        conn.total_blobs, conn.total_events))        

        logging.info('Script finished. Processed files: {}. Processed events: {}'.format(
            conn.total_blobs, conn.total_events))
    except Exception as ex:
        logging.error('An error occurred in the main script: {}'.format(str(ex)))
        logging.error(traceback.format_exc())


class AzureBlobStorageConnector:
    def __init__(self, container_name, storage_account_name=None, managed_identity_credentials=None,  max_concurrent_processing_files=10):
        self.__container_name = container_name
        self.__storage_account_name = storage_account_name
        self.__managed_identity_credentials = managed_identity_credentials
        self.semaphore = asyncio.Semaphore(max_concurrent_processing_files)
        self.script_start_time = int(time.time())
        self.total_blobs = 0
        self.total_events = 0   

    # Connect using managed identity
    def _create_container_client_with_managed_identity(self):
        try:
            return ContainerClient.from_container_url(
                f'https://{self.__storage_account_name}.blob.core.windows.net/{self.__container_name}',
                credential=self.__managed_identity_credentials,
                logging_enable=False,
                max_single_get_size=MAX_CHUNK_SIZE_MB*1024*1024,
                max_chunk_get_size=MAX_CHUNK_SIZE_MB*1024*1024
            )
        except Exception as ex:
            logging.error('An error occurred in _create_container_client_with_managed_identity: {}'.format(str(ex)))
            logging.error(traceback.format_exc())
            return None      
        
    async def get_blobs(self):
        try:
            container_client = self._create_container_client_with_managed_identity()

            logging.info("inside get_blobs function")
            async with container_client:
                async for blob in container_client.list_blobs():
                    if 'ownership-challenge' not in blob['name']:
                        yield blob
        except Exception as ex:
            logging.error(f'An error occurred in get_blobs: {ex}')
            logging.error(traceback.format_exc())

    def check_if_script_runs_too_long(self):
        now = int(time.time())
        duration = now - self.script_start_time
        max_duration = int(MAX_SCRIPT_EXEC_TIME_MINUTES * 60 * 0.85)
        return duration > max_duration
    

    async def delete_blob(self, blob, container_client):
        try:
            logging.info("inside delete_blob function...")
            logging.info("Deleting blob {}".format(blob['name']))
            await container_client.delete_blob(blob['name'])
        except Exception as ex:
            logging.error(f'An error occurred while deleting blob {blob["name"]}: {ex}')
            logging.error(traceback.format_exc())

    async def process_blob(self, blob, container_client):
        try:
            async with self.semaphore:
                logging.info("Start processing {}".format(blob['name']))
                try:
                    logging.info('Using managed identity for authentication to Azure Sentinel.')
                    async with LogsIngestionClient(endpoint=DCR_ENDPOINT_URI, credential=self.__managed_identity_credentials, logging_enable=True) as dcr_logging_client:
                        sentinel = AzureSentinelConnectorAsync(
                            dcr_logging_client = dcr_logging_client,
                            dcr_immutable_id = DCR_IMMUTABLE_ID, 
                            dcr_stream_name = DCR_STREAM_NAME,
                            queue_size=MAX_BUCKET_SIZE)
                        
                        blob_cor = await container_client.download_blob(blob['name'], encoding="utf-8")

                        s = ''
                        async for chunk in blob_cor.chunks():
                            s += chunk.decode()
                            lines = re.split(r'{0}'.format(LINE_SEPARATOR), s)
                            for n, line in enumerate(lines):
                                if n < len(lines) - 1:
                                    if line:
                                        try:
                                            event = json.loads(line)
                                        except JSONDecodeError as je:
                                            logging.error('JSONDecode error while loading json event at line value {}. blob name: {}. Error {}'.format(
                                                line, blob['name'], str(je)))
                                            raise je
                                        except ValueError as e:
                                            logging.error('Error while loading json Event at line value {}. blob name: {}. Error: {}'.format(
                                                line, blob['name'], str(e)))
                                            raise e
                                        await sentinel.send(event)
                                s = line
                        if s:
                            try:
                                event = json.loads(s)
                            except JSONDecodeError as je:
                                logging.error('JSONDecode error while loading json event at line value {}. blob name: {}. Error {}'.format(
                                    line, blob['name'], str(je)))
                                raise je
                            except ValueError as e:
                                logging.error('Error while loading json Event at s value {}. blob name: {}. Error: {}'.format(
                                    line, blob['name'], str(e)))
                                raise e
                            await sentinel.send(event)
                        await sentinel.flush()
                        await self.delete_blob(blob, container_client)
                        self.total_blobs += 1
                        self.total_events += sentinel.successfull_sent_events_number
                        logging.info("Finish processing {}. Sent events: {}".format(
                            blob['name'], sentinel.successfull_sent_events_number))
                        if self.total_blobs % 100 == 0:
                            logging.info('Processed {} files with {} events.'.format(
                                self.total_blobs, self.total_events))
                except Exception as e:
                    logging.error(f'error while connecting to Sentinel and processing blob: {e}')
                    logging.error(traceback.format_exc())
        except Exception as ex:
            logging.error(f"Error in process_blob is {ex}")

