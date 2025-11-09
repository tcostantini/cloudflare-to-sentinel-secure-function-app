from datetime import datetime, timezone
import logging
import json
import asyncio
from collections import deque


class AzureSentinelConnectorAsync:
    def __init__(self,
                 dcr_logging_client=None,
                 dcr_immutable_id=None,
                 dcr_stream_name=None,
                 queue_size=1000, 
                 queue_size_bytes=25 * (2**20)):
        self.dcr_logging_client = dcr_logging_client
        self.dcr_immutable_id = dcr_immutable_id
        self.dcr_stream_name = dcr_stream_name
        self.queue_size = queue_size
        self.queue_size_bytes = queue_size_bytes
        self._queue = deque()
        self.successfull_sent_events_number = 0
        self.failed_sent_events_number = 0
        self.lock = asyncio.Lock()

    async def send(self, event):
        events = None
        async with self.lock:
            self._queue.append(event)
            if len(self._queue) >= self.queue_size:
                events = list(self._queue)
                self._queue.clear()
        if events:
            await self._flush(events)

    async def flush(self):
        await self._flush(list(self._queue))

    async def _flush(self, data: list):
        if data:
            data = self._split_big_request(data)
            await asyncio.gather(*[self._post_data_new_api_managed_identity(d) for d in data])  
    
    async def _post_data_new_api_managed_identity(self, body):
        logging.debug('Start sending data to sentinel')
        events_number = len(body)
        logging.debug('Sending {} event(s) to sentinel'.format(events_number))

        try_number = 1
        while True:
            try:
                logging.debug('Sending data to DCR')
                await self.dcr_logging_client.upload(rule_id=self.dcr_immutable_id, stream_name=self.dcr_stream_name, logs=body)
            except Exception as err:
                if try_number < 3:
                    logging.warning('Error while sending data to Azure Sentinel. Try number: {}. Trying one more time. {}'.format(try_number, err))
                    await asyncio.sleep(try_number)
                    try_number += 1
                else:
                    logging.error(str(err))
                    self.failed_sent_events_number += events_number
                    raise err
            else:
                logging.debug('{} events have been successfully sent to Azure Sentinel'.format(events_number))
                self.successfull_sent_events_number += events_number
                break

    def _check_size(self, queue):
        data_bytes_len = len(json.dumps(queue).encode())
        return data_bytes_len < self.queue_size_bytes

    def _split_big_request(self, queue):
        if self._check_size(queue):
            return [queue]
        else:
            middle = int(len(queue) / 2)
            queues_list = [queue[:middle], queue[middle:]]
            return self._split_big_request(queues_list[0]) + self._split_big_request(queues_list[1])
